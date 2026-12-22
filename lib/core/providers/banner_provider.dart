import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firebase_service.dart';
import '../services/data_status.dart';
import '../services/image_storage_service.dart';
import '../models/reel_model.dart';

class BannerProvider extends SafeChangeNotifier {
  final List<BannerModel> _banners = [];
  bool _isLoading = false;
  String? _error;

  List<BannerModel> get banners => List.unmodifiable(_banners);
  bool get isLoading => _isLoading;
  String? get error => _error;

  final _readCache = ReadCache();
  Future<void> ensureLoaded() =>
      _readCache.isFresh() ? Future.value() : loadBanners();
  Future<void> loadBanners() => _loadBanners();

  Future<void> _loadBanners() {
    _readCache.invalidate();
    return _readCache.run(_fetchData, succeeded: () => _error == null);
  }

  Future<void> _fetchData() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final snap = await FirebaseService.bannersCollection
          .where('isActive', isEqualTo: true)
          .get()
          .timeout(dataReadTimeout);
      _banners
        ..clear()
        ..addAll(snap.docs.map((d) {
          final m = BannerModel.fromFirestore(d);
          // If the Firestore field contains a Hive key/data URL, resolve to a usable URL/data
          final resolved = ImageStorageService.getImageData(m.imageURL);
          return BannerModel(
            id: m.id,
            imageURL: resolved ?? m.imageURL,
            title: m.title,
            link: m.link,
            isActive: m.isActive,
            createdAt: m.createdAt,
          );
        }));
      // Newest first
      _banners.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } on FirebaseException catch (e) {
      _error = dataErrorMessage(e);
    } catch (e) {
      _error = dataErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
