import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:openspeak/ui/gpu_card.dart';
import 'package:openspeak/ui/scroll_fade.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openspeak/app_state.dart';
import 'package:openspeak/core/dictation.dart';
import 'package:openspeak/core/gpu.dart';
import 'package:openspeak/core/model_catalog.dart';
import 'package:openspeak/core/model_manager.dart';
import 'package:openspeak/core/ollama.dart';
import 'package:openspeak/core/perf_monitor.dart';
import 'package:openspeak/core/settings.dart';
import 'package:openspeak/core/updater.dart';
import 'package:openspeak/ui/home_shell.dart';
import 'package:openspeak/ui/i18n.dart';
import 'package:openspeak/ui/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tmp;
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('com.llfbandit.record/messages'),
      (_) async => null,
    );
    settings = Settings();
    await settings.load();
    tmp = await Directory.systemTemp.createTemp('openspeak_widget');
    models = ModelManager()
      ..root = Directory('${tmp.path}/models')
      ..root.createSync();
    gpu = GpuManager()..packDir = Directory('${tmp.path}/gpu');
    settings.setEndpoint('ollama', baseUrl: '');
    ollama = OllamaManager(settings);
    dictation = Dictation(settings, models, gpu, ollama);
    perf = PerfMonitor(gpu);
    updater = Updater(kRepo, kAppVersion);
  });
  tearDownAll(() => tmp.delete(recursive: true));

  testWidgets('navigate all pages, distinguish missing models and inspect runtime', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final width in [1000.0, 760.0, 390.0, 1280.0]) {
      L.apply(width == 760 || width == 390 ? 'en' : 'zh');
      await tester.pumpWidget(const SizedBox());
      tester.view.physicalSize = Size(width, width == 760 ? 510 : 700);
      await tester.pumpWidget(
        MaterialApp(theme: buildTheme(width == 760 ? Brightness.dark : Brightness.light), home: const HomeShell()),
      );
      await tester.pumpAndSettle();
      if (width >= 720) {
        expect(find.text('OpenSpeak'), findsOneWidget);
        final capsule = find.ancestor(
          of: find.text('v${kAppVersion.replaceFirst('-dev.', '.')}'),
          matching: find.byWidgetPredicate((w) => w is Material && w.shape is StadiumBorder),
        );
        expect(capsule, findsOneWidget);
        if (Platform.isWindows) expect(find.byTooltip(t('最小化到托盘', 'Minimize to tray')), findsOneWidget);
      }
      Future<void> go(String zh, String en) async {
        await tester.tap(find.text(t(zh, en)).first);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      await go('模型', 'Models');
      if (width >= 720 && Platform.isWindows) {
        final title = tester.getTopLeft(find.text(t('模型与环境', 'Models & runtime')));
        final tabs = tester.getTopLeft(find.byType(SegmentedButton<bool>));
        expect(title.dx, closeTo(tabs.dx, 1));
      }
      if (width == 1000) expect(find.text('使用中'), findsNothing);
      await go('运行环境', 'Runtime');
      expect(find.textContaining(t('地址无效', 'Invalid URL')), findsOneWidget);
      await go('配置 AI 纠错', 'Configure AI');
      await go('历史', 'History');
      await go('设置', 'Settings');
      final model = kModels.first;
      for (final name in ['.complete', ...model.files.values]) {
        File('${models.dirOf(model).path}/$name').createSync(recursive: true);
      }
      await go('听写', 'Dictate');
      expect(find.text(t('文本', 'Transcript')), findsOneWidget);
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('CUDA readiness is distinct from recording, decoding, and AI correction', (tester) async {
    L.apply('zh');
    final previous = settings.modelId;
    final useGpu = settings.useGpu;
    final marker = File('${gpu.packDir.path}/.complete')..createSync(recursive: true);
    addTearDown(() {
      marker.deleteSync();
      gpu.gpuName = null;
      settings.modelId = previous;
      settings.useGpu = useGpu;
      dictation
        ..state = DictationState.idle
        ..refining = false
        ..loadedModelId = null
        ..loadedProvider = null;
    });
    gpu.gpuName = 'Test';
    settings.modelId = 'sense-voice-fp32';
    settings.useGpu = true;
    dictation.loadedProvider = 'cuda';
    dictation.loadedModelId = settings.modelId;
    Future<void> check(DictationState state, String text, {bool refining = false}) async {
      dictation.state = state;
      dictation.refining = refining;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: GpuCard(key: UniqueKey())),
        ),
      );
      expect(find.textContaining(text), findsOneWidget);
      expect(
        find.textContaining('正在使用 GPU'),
        state == DictationState.processing && !refining ? findsOneWidget : findsNothing,
      );
    }

    await check(DictationState.loading, '正在加载');
    await check(DictationState.idle, '等待听写');
    await check(DictationState.listening, '正在录音');
    await check(DictationState.processing, '正在使用 GPU');
    await check(DictationState.processing, 'AI 纠错', refining: true);
    await check(DictationState.idle, '等待听写');
    await check(DictationState.error, '出现错误');
    dictation.loadedModelId = null;
    await check(DictationState.idle, '等待加载');
    settings.modelId = 'sense-voice-int8';
    await check(DictationState.idle, '使用 CPU');
    settings.useGpu = false;
    await check(DictationState.idle, '已关闭');
  });

  testWidgets('scroll fade follows both edges and clears when the content fits', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final boundary = GlobalKey();
    Future<void> draw(double height) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: RepaintBoundary(
              key: boundary,
              child: SizedBox(
                width: 100,
                height: 100,
                child: ScrollFade(
                  child: ListView(
                    controller: controller,
                    padding: EdgeInsets.zero,
                    children: [Container(color: Colors.white, height: height)],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> check(bool top, bool bottom) async {
      await tester.pumpAndSettle();
      final box = boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await box.toImage();
        final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        image.dispose();
        int alpha(int y) => data.getUint8((100 * y + 50) * 4 + 3);
        expect(alpha(50), 255);
        expect(alpha(2), top ? lessThan(80) : equals(255));
        expect(alpha(97), bottom ? lessThan(80) : equals(255));
      });
    }

    await draw(400);
    await check(false, true);
    controller.jumpTo(100);
    await check(true, true);
    controller.jumpTo(300);
    await check(true, false);
    await draw(100);
    await check(false, false);
  });
}
