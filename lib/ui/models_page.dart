import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../core/dictation.dart';
import '../core/model_catalog.dart';
import '../core/ollama.dart';
import 'gpu_card.dart';
import 'home_shell.dart';
import 'i18n.dart';
import 'theme.dart';
import 'widgets.dart';

class ModelsPage extends StatefulWidget {
  const ModelsPage({super.key, required this.onOpenRefine});
  final VoidCallback onOpenRefine;

  @override
  State<ModelsPage> createState() => _ModelsPageState();
}

class _ModelsPageState extends State<ModelsPage> {
  bool environment = HomeShell.showRuntime || gpu.busy || gpu.paused || ollama.installing || ollama.pendingDir != null;

  @override
  void initState() {
    super.initState();
    HomeShell.showRuntime = false;
    if (environment) ollama.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([models, settings, dictation, gpu, ollama]),
      builder: (context, _) {
        final installed = platformModels.where(models.isInstalled).toList();
        final available = platformModels.where((m) => !installed.contains(m)).toList();
        return PageFrame(
          title: t('模型与环境', 'Models & runtime'),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: false, label: Text(t('语音模型', 'Speech models'))),
                  ButtonSegment(value: true, label: Text(t('运行环境', 'Runtime'))),
                ],
                selected: {environment},
                onSelectionChanged: (values) {
                  setState(() => environment = values.first);
                  if (environment) ollama.refresh();
                },
              ),
            ),
            if (environment) ...[
              _ollama(context),
              if (gpu.supported) const GpuCard(),
              if (Platform.isWindows || Platform.isLinux)
                SectionCard(
                  title: t('本地存储', 'Local storage'),
                  icon: Icons.folder_outlined,
                  children: [
                    _folder(t('配置与历史', 'Settings & history'), models.root.parent.path),
                    _folder(t('语音模型', 'Speech models'), models.root.path),
                    if (gpu.packDir.existsSync()) _folder(t('GPU 加速包', 'CUDA pack'), gpu.packDir.path),
                    if (gpu.busy || gpu.paused)
                      _folder(t('GPU 下载缓存', 'CUDA cache'), p.join(gpu.packDir.parent.path, 'gpu-download')),
                  ],
                ),
            ] else ...[
              if (installed.isNotEmpty) ...[
                _heading(context, t('已安装', 'Installed'), installed.length),
                for (final m in installed) _ModelTile(m),
              ],
              if (available.isNotEmpty) ...[
                _heading(context, t('可下载', 'Available'), available.length),
                for (final m in available) _ModelTile(m),
              ],
            ],
          ],
        );
      },
    );
  }

  Widget _heading(BuildContext context, String title, int count) => Text(
    '$title  ·  $count',
    style: Theme.of(context).textTheme.titleSmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
  );

  Widget _ollama(BuildContext context) {
    final state = ollama.installing
        ? t('安装中', 'Installing')
        : ollama.starting
        ? t('启动中', 'Starting')
        : switch (ollama.status) {
            OllamaStatus.running => t('运行中', 'Running'),
            OllamaStatus.stopped => settings.ollamaAutoStart ? t('按需启动', 'On demand') : t('已停止', 'Stopped'),
            OllamaStatus.missing => t('未安装', 'Not installed'),
            OllamaStatus.remote => t('连接失败', 'Unreachable'),
            OllamaStatus.unsupported => t('仅支持远程连接', 'Remote only'),
            OllamaStatus.invalid => t('地址无效', 'Invalid URL'),
            OllamaStatus.unknown => t('正在检查…', 'Checking…'),
          };
    final model = settings.endpointOf('ollama').model;
    return SectionCard(
      title: 'Ollama · $state',
      icon: Icons.auto_awesome_outlined,
      trailing: IconButton(
        tooltip: t('重新检测', 'Check again'),
        icon: const Icon(Icons.refresh_rounded),
        onPressed: ollama.installing || ollama.starting ? null : ollama.refresh,
      ),
      children: [
        if (ollama.error != null)
          Text(
            ollama.error!,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        if (ollama.endpoint != null)
          SelectableText(
            [
              if (ollama.version != null) 'v${ollama.version}',
              ollama.isLocal ? t('本机', 'Local') : t('远程', 'Remote'),
              ollama.apiBase.toString(),
            ].join('  ·  '),
          ),
        const SizedBox(height: 6),
        Text(
          [
            settings.llmEnabled && settings.llmProvider == 'ollama'
                ? t('用于 AI 纠错', 'AI correction')
                : t('未启用 Ollama 纠错', 'Ollama correction off'),
            if (model.isNotEmpty) model,
            if (model.isNotEmpty && ollama.status == OllamaStatus.running)
              ollama.hasModel(model) ? t('已就绪', 'Ready') : t('未找到模型', 'Model missing'),
          ].join('  ·  '),
        ),
        if (ollama.managed) ...[
          _folder(t('Ollama 程序', 'Ollama program'), settings.ollamaDir),
          _folder(t('AI 模型', 'AI models'), ollama.modelDirectory!),
          if (ollama.pulling != null || Directory(p.join(settings.ollamaDir, 'downloads')).existsSync())
            _folder(t('模型下载缓存', 'Download cache'), p.join(settings.ollamaDir, 'downloads')),
        ] else if (ollama.isLocal && ollama.exe != null)
          _folder(t('外部安装', 'External install'), p.dirname(ollama.exe!))
        else if (ollama.status == OllamaStatus.missing)
          _folder(t('默认安装位置', 'Default location'), ollama.pendingDir ?? OllamaManager.defaultDir),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            if (ollama.status == OllamaStatus.stopped)
              FilledButton.tonal(
                onPressed: ollama.starting ? null : ollama.start,
                child: Text(ollama.starting ? t('启动中…', 'Starting…') : t('启动服务', 'Start service')),
              ),
            TextButton.icon(
              onPressed: widget.onOpenRefine,
              icon: const Icon(Icons.tune_rounded, size: 18),
              label: Text(t('配置 AI 纠错', 'Configure AI')),
            ),
          ],
        ),
      ],
    );
  }

  Widget _folder(String label, String dir) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(color: Theme.of(context).colorScheme.primary),
              ),
              SelectableText(dir, style: const TextStyle(fontSize: 13)),
            ],
          ),
        ),
        IconButton(
          tooltip: t('复制路径', 'Copy path'),
          icon: const Icon(Icons.copy_rounded, size: 18),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: dir));
            if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t('路径已复制', 'Path copied'))));
          },
        ),
        IconButton(
          tooltip: t('打开目录', 'Open folder'),
          icon: const Icon(Icons.folder_open_rounded, size: 20),
          onPressed: !Directory(dir).existsSync()
              ? null
              : () async {
                  try {
                    if (await launchUrl(Uri.directory(dir), mode: LaunchMode.externalApplication)) return;
                  } catch (_) {}
                  if (mounted) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(t('无法打开目录', 'Could not open folder'))));
                  }
                },
        ),
      ],
    ),
  );
}

class _ModelTile extends StatelessWidget {
  const _ModelTile(this.m);
  final ModelSpec m;

  Future<void> _download() async {
    await models.download(m);
    if (models.isInstalled(m) && !models.isInstalled(modelById(settings.modelId) ?? m)) {
      await settings.update((s) => s.modelId = m.id);
    }
    await dictation.ensureModel();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final installed = models.isInstalled(m);
    final selected = installed && settings.modelId == m.id;
    final busy = models.progress[m.id];
    final partial = busy == null ? models.partialBytes(m) : 0;
    final err = models.errors[m.id];
    final meta = TextStyle(color: scheme.outline, fontSize: 12);
    return Card(
      shape: selected
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(kCardRadius),
              side: BorderSide(color: scheme.primary, width: 1.6),
            )
          : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, box) {
                final info = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(m.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                        if (selected)
                          _tag(
                            context,
                            dictation.loadedModelId == m.id && dictation.engine.isLoaded
                                ? t('使用中', 'In use')
                                : t('已选中', 'Selected'),
                            scheme.primary,
                          ),
                        if (m.gpuRecommended) _tag(context, t('建议 GPU', 'GPU'), Colors.green),
                        if (!m.punctuation) _tag(context, t('无标点', 'No punct.'), scheme.outline),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(L.zh ? m.descZh : m.descEn, style: TextStyle(color: scheme.onSurfaceVariant, height: 1.4)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 14,
                      runSpacing: 4,
                      children: [
                        _meta(Icons.translate_rounded, m.langs, meta),
                        _meta(Icons.save_alt_rounded, '${m.sizeMB} MB', meta),
                        if (gpu.available) _vram(context, meta),
                      ],
                    ),
                  ],
                );
                if (busy != null || partial > 0) return info;
                final actions = _actions(context, installed, selected);
                if (box.maxWidth < 480) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      info,
                      const SizedBox(height: 10),
                      Align(alignment: Alignment.centerRight, child: actions),
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: info),
                    const SizedBox(width: 12),
                    actions,
                  ],
                );
              },
            ),
            if (busy != null || partial > 0) ...[
              const SizedBox(height: 14),
              DownloadPanel(
                received: busy?.received ?? partial,
                total: busy?.total ?? m.sizeMB * 1024 * 1024,
                source: busy?.source,
                extracting: busy?.stage == 'extract',
                paused: busy == null,
                onPause: () => models.pause(m),
                onResume: _download,
                onCancel: () => models.cancel(m),
              ),
            ],
            if (err != null) ...[
              const SizedBox(height: 8),
              Text(
                err,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: scheme.error, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _meta(IconData icon, String text, TextStyle style) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 14, color: style.color),
      const SizedBox(width: 4),
      Flexible(child: Text(text, style: style)),
    ],
  );

  /// Estimated GPU memory; models outside the GPU set run on the CPU.
  Widget _vram(BuildContext context, TextStyle style) {
    if (!m.gpuRecommended || m.vramMB == 0) {
      return _meta(Icons.memory_rounded, t('CPU 运行 · 不占显存', 'Runs on CPU · no VRAM'), style);
    }
    final total = gpu.memoryTotalMB;
    final gb = (m.vramMB / 1024).toStringAsFixed(1);
    final text = total != null
        ? t(
            '显存约 $gb GB / ${(total / 1024).toStringAsFixed(0)} GB',
            'VRAM ≈ $gb GB / ${(total / 1024).toStringAsFixed(0)} GB',
          )
        : t('显存约 $gb GB', 'VRAM ≈ $gb GB');
    final tight = total != null && m.vramMB > total * 0.8;
    return Tooltip(
      message: t(
        '使用 GPU 加速时的预估显存占用（实测峰值，含 CUDA 运行时）',
        'Estimated GPU memory with CUDA (measured peak incl. the CUDA runtime)',
      ),
      child: _meta(
        Icons.memory_rounded,
        text,
        tight ? style.copyWith(color: Theme.of(context).colorScheme.error) : style,
      ),
    );
  }

  Widget _actions(BuildContext context, bool installed, bool selected) {
    if (!installed) {
      return FilledButton.tonalIcon(
        icon: const Icon(Icons.download_rounded, size: 18),
        label: Text(t('下载', 'Download')),
        onPressed: _download,
      );
    }
    if (dictation.isActive || dictation.state == DictationState.loading) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!selected)
          FilledButton(
            onPressed: () async {
              await settings.update((s) => s.modelId = m.id);
              await dictation.ensureModel(force: true);
            },
            child: Text(t('使用', 'Use')),
          ),
        OsMoreMenu(
          tooltip: t('更多', 'More'),
          actions: [
            OsMenuAction(Icons.delete_outline_rounded, t('删除模型', 'Delete model'), () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text(t('删除语音模型？', 'Remove speech model?')),
                  content: Text(m.name),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('取消', 'Cancel'))),
                    FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t('删除', 'Remove'))),
                  ],
                ),
              );
              if (ok != true || dictation.isActive || dictation.state == DictationState.loading) return;
              if (settings.modelId == m.id) {
                await dictation.engine.dispose();
                dictation.loadedModelId = dictation.loadedProvider = null;
              }
              await models.delete(m);
            }, destructive: true),
          ],
        ),
      ],
    );
  }

  Widget _tag(BuildContext context, String label, Color c) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
    child: Text(
      label,
      style: TextStyle(fontSize: 11, color: c, fontWeight: FontWeight.w600),
    ),
  );
}
