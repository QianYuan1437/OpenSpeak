import 'dart:io';

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../core/gpu.dart';
import '../core/dictation.dart';
import 'i18n.dart';
import 'widgets.dart';

/// GPU acceleration: CUDA pack download and on/off switch (desktop + NVIDIA).
class GpuCard extends StatelessWidget {
  const GpuCard({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = TextStyle(color: scheme.onSurfaceVariant);
    if (!gpu.available) {
      return SectionCard(
        title: t('GPU 加速', 'GPU acceleration'),
        icon: Icons.bolt_rounded,
        children: [
          Text(t('未检测到 NVIDIA 显卡，将使用 CPU 识别（SenseVoice 在 CPU 上已足够快）。',
              'No NVIDIA GPU detected; using CPU (SenseVoice is already fast on CPU).'), style: muted),
        ],
      );
    }
    final locked = dictation.isActive || dictation.state == DictationState.loading;
    final pr = gpu.progress;
    final on = settings.useGpu && gpu.ready;
    final cudaLoaded = dictation.currentProvider == 'cuda';
    final needsRestart = on && GpuManager.cpuLibLoaded;
    String status() {
      if (!on) return t('CUDA 加速包已安装，GPU 加速已关闭。', 'CUDA installed. GPU acceleration is off.');
      if (dictation.state == DictationState.loading) {
        return t('正在加载语音模型…', 'Loading the speech model…');
      }
      if (dictation.state == DictationState.error) {
        return t('语音识别出现错误，请查看听写页。', 'Speech recognition error. See Dictate for details.');
      }
      if (dictation.currentModel?.gpuRecommended == false) {
        return t('当前模型使用 CPU。切换到支持 GPU 的模型后可启用 CUDA。',
            'This model uses the CPU. Select a GPU-compatible model to use CUDA.');
      }
      if (needsRestart) return t('已开启，重启 OpenSpeak 后生效。', 'Restart OpenSpeak to enable CUDA.');
      if (!cudaLoaded) return t('GPU 加速已开启，等待加载语音模型。', 'GPU enabled. Waiting for a speech model.');
      if (dictation.recognizing) return t('正在使用 GPU（CUDA）识别。', 'Recognizing on the GPU (CUDA).');
      if (dictation.state == DictationState.listening) return t('正在录音，CUDA 已就绪。', 'Recording. CUDA is ready.');
      if (dictation.state == DictationState.processing && dictation.refining) return t('识别已完成，正在进行 AI 纠错。', 'Recognition complete. Refining text.');
      return t('CUDA 已就绪，等待听写。', 'CUDA is ready. Waiting for dictation.');
    }
    return SectionCard(
      title: t('GPU 加速', 'GPU acceleration'),
      icon: Icons.bolt_rounded,
      trailing: Switch(
        value: on,
        onChanged: gpu.ready && !locked
            ? (v) async {
                await settings.update((s) => s.useGpu = v);
                await dictation.ensureModel(force: true);
              }
            : null,
      ),
      children: [
        Text('${gpu.gpuName} · ${t('驱动', 'driver')} ${gpu.driverVersion ?? '-'}',
            style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        if (gpu.ready)
          Text(status(), style: muted)
        else
          Text(
            t('需要下载 CUDA 加速包（约 1.5 GB，含 cuDNN / cuBLAS，大部分从国内 PyPI 镜像下载），无需安装 CUDA 工具包。',
                'Needs the CUDA pack (~1.5 GB incl. cuDNN / cuBLAS, mostly from PyPI mirrors); no CUDA toolkit install required.'),
            style: muted,
          ),
        if (gpu.ready && GpuManager.gpuLibLoaded && !on)
          Text(t('重启后可删除已加载的加速包。', 'Restart before removing the loaded pack.'), style: muted),
        if (pr != null || gpu.paused) ...[
          const SizedBox(height: 14),
          DownloadPanel(
            received: pr?.received ?? gpu.partialBytes,
            total: pr?.total ?? gpu.lastTotal,
            source: pr?.source,
            extracting: pr?.stage == 'extract',
            paused: pr == null,
            onPause: gpu.pause,
            onResume: dictation.installGpu,
            onCancel: gpu.cancel,
          ),
        ],
        if (gpu.error != null) ...[
          const SizedBox(height: 8),
          Text(gpu.error!, maxLines: 4, overflow: TextOverflow.ellipsis,
              style: TextStyle(color: scheme.error, fontSize: 12)),
        ],
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (pr != null || gpu.paused)
            const SizedBox.shrink()
          else if (!gpu.ready)
            FilledButton.tonalIcon(
              icon: const Icon(Icons.download_rounded, size: 18),
              label: Text(t('下载 CUDA 加速包', 'Download CUDA pack')),
              onPressed: dictation.installGpu,
            )
          else ...[
            if (needsRestart && !cudaLoaded && !locked)
              FilledButton.icon(
                icon: const Icon(Icons.restart_alt_rounded, size: 18),
                label: Text(t('立即重启', 'Restart now')),
                onPressed: _restart,
              ),
            TextButton(
              onPressed: locked || GpuManager.gpuLibLoaded ? null : () async {
                final yes = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
                  title: Text(t('删除 CUDA 加速包？', 'Remove the CUDA pack?')),
                  content: Text(t('删除后使用 CPU 识别。语音模型会保留。', 'Recognition will use the CPU. Speech models are kept.')),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('取消', 'Cancel'))),
                    FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t('删除', 'Remove'))),
                  ],
                ));
                if (yes != true || dictation.isActive || GpuManager.gpuLibLoaded) return;
                await settings.update((s) => s.useGpu = false);
                await gpu.uninstall();
              },
              child: Text(t('删除加速包', 'Remove pack')),
            ),
          ],
        ]),
      ],
    );
  }

  static Future<void> _restart() async {
    await Process.start(Platform.resolvedExecutable, [if (Platform.isWindows) '--restart'], mode: ProcessStartMode.detached);
    await dictation.llm.close();
    exit(0);
  }
}
