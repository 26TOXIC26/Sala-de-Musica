abstract class DeviceNetwork {
  bool get online;

  Stream<bool> get changes;

  void dispose();
}
