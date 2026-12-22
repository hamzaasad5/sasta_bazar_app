import '../models/review_model.dart';
import '../services/firebase_service.dart';
import '../services/data_status.dart';

class ReviewProvider extends SafeChangeNotifier {
  List<ReviewModel> _reviews = [];
  List<ReviewModel> _productReviews = [];
  bool _isLoading = false;
  String? _error;

  List<ReviewModel> get reviews => _reviews;
  List<ReviewModel> get productReviews => _productReviews;
  bool get isLoading => _isLoading;
  String? get error => _error;

  ReviewProvider();

  Future<void> loadReviews() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final snapshot = await FirebaseService.reviewsCollection
          .orderBy('createdAt', descending: true)
          .get()
          .timeout(dataReadTimeout);

      _reviews =
          snapshot.docs.map((doc) => ReviewModel.fromFirestore(doc)).toList();

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = dataErrorMessage(e);
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadUserReviews(String userId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final snapshot = await FirebaseService.reviewsCollection
          .where('userId', isEqualTo: userId)
          .get()
          .timeout(dataReadTimeout);
      _reviews =
          snapshot.docs.map((doc) => ReviewModel.fromFirestore(doc)).toList();
    } catch (error) {
      _error = dataErrorMessage(error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadProductReviews(String productId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final snapshot = await FirebaseService.reviewsCollection
          .where('productId', isEqualTo: productId)
          .get()
          .timeout(dataReadTimeout);

      _productReviews =
          snapshot.docs.map((doc) => ReviewModel.fromFirestore(doc)).toList();

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = dataErrorMessage(e);
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addReview(ReviewModel review) async {
    try {
      // Persist review to Firestore
      await FirebaseService.reviewsCollection.add(review.toMap());

      // Reload reviews
      await loadReviews();
      await loadProductReviews(review.productId);

      // Update product rating and review count
      await _updateProductReviewStats(review.productId);

      return true;
    } catch (e) {
      _error = dataErrorMessage(e);
      notifyListeners();
      return false;
    }
  }

  Future<void> _updateProductReviewStats(String productId) async {
    try {
      // Get all reviews for this product
      final snapshot = await FirebaseService.reviewsCollection
          .where('productId', isEqualTo: productId)
          .get()
          .timeout(dataReadTimeout);

      final reviews =
          snapshot.docs.map((doc) => ReviewModel.fromFirestore(doc)).toList();

      // Calculate average rating
      double totalRating = 0;
      for (var review in reviews) {
        totalRating += review.rating;
      }

      final averageRating =
          reviews.isEmpty ? 0.0 : totalRating / reviews.length;
      final reviewCount = reviews.length;

      // Update product document
      await FirebaseService.productsCollection.doc(productId).update({
        'rating': averageRating,
        'reviewCount': reviewCount,
      });
    } catch (e) {
      print('Error updating product review stats: $e');
    }
  }

  int getUserReviewCount(String userId) {
    return _reviews.where((review) => review.userId == userId).length;
  }
}
