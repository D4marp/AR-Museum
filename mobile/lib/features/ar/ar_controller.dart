// Contract for the device PoC. Native adapters are a required subsequent gate.
enum ArSupport { supported, unsupported, notImplemented }

enum ArTracking { initializing, searching, tracking, lost }

abstract interface class ArController {
  Future<ArSupport> checkSupport();
  Stream<ArTracking> get tracking;
  Future<void> start(String localModelPath);
  Future<void> place();
  Future<void> rotate(double radians);
  Future<void> scale(double factor);
  Future<void> reset();
  Future<void> dispose();
}
