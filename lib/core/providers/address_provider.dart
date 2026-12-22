import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firebase_service.dart';
import '../services/data_status.dart';

class AddressModel {
  final String id;
  final String userId;
  final String name;
  final String phone;
  final String address;
  final String city;
  final String postalCode;
  final bool isDefault;

  AddressModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.phone,
    required this.address,
    required this.city,
    required this.postalCode,
    required this.isDefault,
  });

  factory AddressModel.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return AddressModel(
      id: doc.id,
      userId: d['userId'] ?? '',
      name: d['name'] ?? '',
      phone: d['phone'] ?? '',
      address: d['address'] ?? '',
      city: d['city'] ?? '',
      postalCode: d['postalCode'] ?? '',
      isDefault: d['isDefault'] ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
        'userId': userId,
        'name': name,
        'phone': phone,
        'address': address,
        'city': city,
        'postalCode': postalCode,
        'isDefault': isDefault,
      };
}

class AddressProvider extends SafeChangeNotifier {
  final List<AddressModel> _addresses = [];
  bool _isLoading = false;
  String? _error;

  List<AddressModel> get addresses => List.unmodifiable(_addresses);
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadUserAddresses(String userId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final snap = await FirebaseService.firestore
          .collection('addresses')
          .where('userId', isEqualTo: userId)
          .get()
          .timeout(dataReadTimeout);
      _addresses
        ..clear()
        ..addAll(snap.docs.map(AddressModel.fromDoc));
      // Ensure only one default
      if (_addresses.where((a) => a.isDefault).length > 1) {
        final first = _addresses.firstWhere((a) => a.isDefault);
        for (final a
            in _addresses.where((a) => a.isDefault && a.id != first.id)) {
          await FirebaseService.firestore
              .collection('addresses')
              .doc(a.id)
              .update({'isDefault': false});
        }
      }
    } catch (e) {
      _error = dataErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addAddress(AddressModel addr) async {
    await FirebaseService.firestore.collection('addresses').add(addr.toMap());
    await loadUserAddresses(addr.userId);
  }

  Future<void> setDefault(String userId, String addressId) async {
    // Unset existing defaults
    final batch = FirebaseService.firestore.batch();
    final snap = await FirebaseService.firestore
        .collection('addresses')
        .where('userId', isEqualTo: userId)
        .get()
        .timeout(dataReadTimeout);
    for (final d in snap.docs) {
      batch.update(d.reference, {'isDefault': d.id == addressId});
    }
    await batch.commit();
    await loadUserAddresses(userId);
  }

  Future<void> deleteAddress(String id, String userId) async {
    await FirebaseService.firestore.collection('addresses').doc(id).delete();
    await loadUserAddresses(userId);
  }

  AddressModel? get defaultAddress => _addresses.firstWhere((a) => a.isDefault,
      orElse: () => _addresses.isNotEmpty
          ? _addresses.first
          : AddressModel(
              id: '',
              userId: '',
              name: '',
              phone: '',
              address: '',
              city: '',
              postalCode: '',
              isDefault: false));
}
