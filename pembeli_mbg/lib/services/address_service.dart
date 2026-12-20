import 'package:flutter/foundation.dart';
import 'api_service.dart';

class AddressItem {
  final String id;
  String nama;
  String phone;
  String area;
  String street;
  String detail;
  bool isUtama;

  AddressItem({
    required this.id,
    required this.nama,
    required this.phone,
    required this.area,
    required this.street,
    required this.detail,
    this.isUtama = false,
  });

  String get formattedDisplayAddress {
    final buffer = StringBuffer();
    if (street.isNotEmpty) {
      buffer.write(street);
    }
    if (detail.isNotEmpty) {
      buffer.write(' ($detail)');
    }
    if (area.isNotEmpty) {
      if (buffer.isNotEmpty) buffer.write('\n');
      buffer.write(area.replaceAll('\n', ', '));
    }
    return buffer.toString();
  }
}

class AddressService {
  AddressService._() {
    addresses.value = [];
    syncFromApi();
  }

  Future<void> syncFromApi() async {
    try {
      final raw = await ApiService.getAddresses();
      addresses.value = raw.map<AddressItem>((a) {
        return AddressItem(
          id: (a['id'] ?? '').toString(),
          nama: (a['nama_penerima'] ?? '').toString(),
          phone: (a['phone'] ?? '').toString(),
          area: (a['area'] ?? '').toString(),
          street: (a['street'] ?? '').toString(),
          detail: (a['detail'] ?? '').toString(),
          isUtama: a['is_utama'] == true || a['is_utama'] == 1,
        );
      }).toList();
    } catch (_) {
      // Tetap kosong jika belum login atau offline
    }
  }

  static final AddressService instance = AddressService._();

  final ValueNotifier<List<AddressItem>> addresses = ValueNotifier<List<AddressItem>>([]);

  void addAddress({
    required String nama,
    required String phone,
    required String area,
    required String street,
    required String detail,
    bool setAsUtama = false,
  }) {
    final newItem = AddressItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      nama: nama,
      phone: phone,
      area: area,
      street: street,
      detail: detail,
      isUtama: setAsUtama || addresses.value.isEmpty,
    );

    final current = List<AddressItem>.from(addresses.value);
    if (newItem.isUtama) {
      for (final item in current) {
        item.isUtama = false;
      }
    }
    current.add(newItem);
    addresses.value = current;
    ApiService.addAddress(
      namaPenerima: nama,
      phone: phone,
      area: area,
      street: street,
      detail: detail,
      isUtama: newItem.isUtama,
    ).then((_) => syncFromApi()).catchError((_) {});
  }

  void updateAddress({
    required String id,
    required String nama,
    required String phone,
    required String area,
    required String street,
    required String detail,
  }) {
    final current = List<AddressItem>.from(addresses.value);
    final index = current.indexWhere((a) => a.id == id);
    if (index != -1) {
      final old = current[index];
      current[index] = AddressItem(
        id: old.id,
        nama: nama,
        phone: phone,
        area: area,
        street: street,
        detail: detail,
        isUtama: old.isUtama,
      );
      addresses.value = current;
      final numId = int.tryParse(id);
      if (numId != null) {
        ApiService.updateAddress(
          id: numId,
          namaPenerima: nama,
          phone: phone,
          area: area,
          street: street,
          detail: detail,
        ).catchError((_) {});
      }
    }
  }

  void deleteAddress(String id) {
    final current = List<AddressItem>.from(addresses.value);
    final wasUtama = current.firstWhere((a) => a.id == id, orElse: () => current.first).isUtama;
    current.removeWhere((a) => a.id == id);

    if (wasUtama && current.isNotEmpty) {
      current.first.isUtama = true;
    }
    addresses.value = current;
    final numId = int.tryParse(id);
    if (numId != null) {
      ApiService.deleteAddress(numId).catchError((_) {});
    }
  }

  void setUtama(String id) {
    final current = List<AddressItem>.from(addresses.value);
    for (final item in current) {
      item.isUtama = (item.id == id);
    }
    addresses.value = current;
    final numId = int.tryParse(id);
    if (numId != null) {
      ApiService.updateAddress(id: numId, isUtama: true).catchError((_) {});
    }
  }
}
