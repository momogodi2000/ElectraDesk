enum DataMode { localMaster, remoteClient }

extension DataModeX on DataMode {
  String get storageValue {
    switch (this) {
      case DataMode.localMaster:
        return 'MASTER';
      case DataMode.remoteClient:
        return 'CLIENT';
    }
  }

  static DataMode fromStorage(String? value) {
    if (value?.toUpperCase() == 'CLIENT') {
      return DataMode.remoteClient;
    }
    return DataMode.localMaster;
  }
}
