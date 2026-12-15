import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/models/catalog.dart';

class ScannerScreen extends ConsumerStatefulWidget {
  const ScannerScreen({super.key});
  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen>
    with WidgetsBindingObserver {
  final controller = MobileScannerController(
    autoStart: false,
    formats: [BarcodeFormat.qrCode, BarcodeFormat.code128],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  final input = TextEditingController();
  bool busy = false, cameraFailed = false, pausedForError = false;
  String? error;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => startCamera());
  }

  Future<void> startCamera() async {
    if (!mounted || busy || pausedForError) return;
    try {
      await controller.start();
    } catch (_) {
      if (mounted) setState(() => cameraFailed = true);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(startCamera());
    } else {
      unawaited(controller.stop());
    }
  }

  Future<void> lookup(String raw) async {
    if (busy || pausedForError) return;
    final s = AppLocalizations.of(context)!;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await controller.stop();
      if (normalizeScanCode(raw) == null) throw const FormatException();
      final item = await ref.read(repositoryProvider).scan(raw);
      if (!mounted) return;
      if (item == null) {
        setState(() => error = s.unknownCode);
      } else {
        // One route replacement and one visit per accepted scanner session.
        final store = ref.read(guestProvider.notifier);
        await store.recordScan(item.id);
        if (mounted) {
          context.pushReplacement('/collection/${item.id}', extra: item);
        }
        return;
      }
    } on FormatException {
      if (mounted) setState(() => error = s.invalidCode);
    } catch (_) {
      if (mounted) setState(() => error = s.scanError);
    }
    if (mounted) {
      setState(() {
        busy = false;
        pausedForError = true;
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    input.dispose();
    unawaited(controller.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(s.scan),
        actions: [
          ValueListenableBuilder(
            valueListenable: controller,
            builder: (_, camera, _) => IconButton(
              tooltip: s.flash,
              onPressed:
                  !camera.isRunning ||
                      camera.torchState == TorchState.unavailable
                  ? null
                  : () async {
                      try {
                        await controller.toggleTorch();
                      } catch (_) {
                        /* Manual input remains available. */
                      }
                    },
              icon: const Icon(Icons.flash_on_outlined),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(s.scanTitle, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 16),
          Text(s.scanHint),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: SizedBox(
              height: 280,
              child: cameraFailed
                  ? const CameraUnavailable()
                  : MobileScanner(
                      controller: controller,
                      onDetect: (capture) {
                        if (!busy && !pausedForError) {
                          final value = capture.barcodes.firstOrNull?.rawValue;
                          if (value != null) unawaited(lookup(value));
                        }
                      },
                      errorBuilder: (_, _) => const CameraUnavailable(),
                    ),
            ),
          ),
          const SizedBox(height: 24),
          Text(s.manual, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          TextField(
            controller: input,
            enabled: !busy,
            textCapitalization: TextCapitalization.characters,
            maxLength: 32,
            decoration: InputDecoration(
              hintText: s.codeHint,
              labelText: s.codeLabel,
              counterText: '',
            ),
            onSubmitted: busy
                ? null
                : (v) {
                    pausedForError = false;
                    lookup(v);
                  },
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ),
          FilledButton(
            onPressed: busy
                ? null
                : () {
                    pausedForError = false;
                    lookup(input.text);
                  },
            child: busy
                ? const SizedBox.square(
                    dimension: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(s.openCollection),
          ),
          if (pausedForError)
            TextButton(
              onPressed: () {
                setState(() {
                  pausedForError = false;
                  error = null;
                });
                startCamera();
              },
              child: Text(s.rescan),
            ),
        ],
      ),
    );
  }
}

class CameraUnavailable extends StatelessWidget {
  const CameraUnavailable({super.key});
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xff131b1b),
    child: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.no_photography_outlined,
              color: Colors.white,
              size: 40,
            ),
            const SizedBox(height: 12),
            Text(
              AppLocalizations.of(context)!.cameraError,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
      ),
    ),
  );
}
