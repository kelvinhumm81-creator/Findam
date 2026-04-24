import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:path/path.dart' as path;
import 'package:mime/mime.dart';

class ImageUploadService {
  static final SupabaseClient _supabase = Supabase.instance.client;
  static const String _bucketName = 'item-images';

  // Upload image from XFile (image_picker)
  static Future<String> uploadImage(
    XFile imageFile, {
    String? customPath,
  }) async {
    try {
      final fileName = customPath ?? _generateFileName(imageFile.name);
      final filePath = 'items/$fileName';
      final mimeType = await _getMimeType(imageFile);
      final bytes = await imageFile.readAsBytes();

      await _supabase.storage
          .from(_bucketName)
          .uploadBinary(
            filePath,
            bytes,
            fileOptions: FileOptions(
              cacheControl: '3600',
              upsert: false,
              contentType: mimeType,
            ),
          );

      return filePath;
    } catch (e) {
      throw Exception('Failed to upload image: $e');
    }
  }

  // Upload multiple images
  static Future<List<String>> uploadImages(List<XFile> imageFiles) async {
    try {
      final uploadPromises = imageFiles.map((file) => uploadImage(file));
      final results = await Future.wait(uploadPromises);
      return results;
    } catch (e) {
      throw Exception('Failed to upload images: $e');
    }
  }

  static String resolveImageUrl(String imageUrlOrPath) {
    return getPublicUrl(imageUrlOrPath);
  }

  static String getPublicUrl(String imageUrlOrPath) {
    final trimmedUrl = imageUrlOrPath.trim();
    if (trimmedUrl.isEmpty) {
      return trimmedUrl;
    }

    final normalizedPath = _extractStoragePath(trimmedUrl);
    if (normalizedPath.startsWith('http://') || normalizedPath.startsWith('https://')) {
      return _normalizeUrl(normalizedPath);
    }

    final publicUrl = _supabase.storage.from(_bucketName).getPublicUrl(normalizedPath);
    return _normalizeUrl(publicUrl);
  }

  static String _extractStoragePath(String urlOrPath) {
    final trimmed = urlOrPath.trim();
    if (trimmed.isEmpty) return trimmed;

    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      try {
        final uri = Uri.parse(trimmed);
        if (uri.pathSegments.contains(_bucketName)) {
          final bucketIndex = uri.pathSegments.indexOf(_bucketName);
          final objectPath = uri.pathSegments.sublist(bucketIndex + 1).join('/');
          return objectPath;
        }
      } catch (_) {
        return trimmed;
      }
    }

    return trimmed.replaceFirst(RegExp(r'^/+'), '');
  }

  static String _normalizeUrl(String url) {
    try {
      final uri = Uri.parse(url);
      return uri.toString();
    } catch (_) {
      return Uri.encodeFull(url);
    }
  }

  // Delete image from storage
  static Future<void> deleteImage(String imageUrl) async {
    try {
      // Extract file path from URL
      final uri = Uri.parse(imageUrl);
      final pathSegments = uri.pathSegments;
      final filePath = pathSegments
          .sublist(pathSegments.indexOf(_bucketName) + 1)
          .join('/');

      await _supabase.storage.from(_bucketName).remove([filePath]);
    } catch (e) {
      throw Exception('Failed to delete image: $e');
    }
  }

  // Delete multiple images
  static Future<void> deleteImages(List<String> imageUrls) async {
    try {
      final filePaths = <String>[];

      for (final url in imageUrls) {
        final uri = Uri.parse(url);
        final pathSegments = uri.pathSegments;
        final filePath = pathSegments
            .sublist(pathSegments.indexOf(_bucketName) + 1)
            .join('/');
        filePaths.add(filePath);
      }

      if (filePaths.isNotEmpty) {
        await _supabase.storage.from(_bucketName).remove(filePaths);
      }
    } catch (e) {
      throw Exception('Failed to delete images: $e');
    }
  }

  // Compress image before upload (optional utility)
  // Note: Requires 'image_picker' or 'flutter_image_compress' package
  // For full compression support, add to pubspec.yaml:
  // flutter_image_compress: ^latest_version
  static Future<XFile> compressImage(
    XFile imageFile, {
    int quality = 80,
    int maxWidth = 1920,
    int maxHeight = 1080,
  }) async {
    // TODO: Implement compression using flutter_image_compress package
    // Example implementation when package is added:
    // final compressedPath = await FlutterImageCompress.compressAndGetFile(
    //   imageFile.path,
    //   '${imageFile.path}_compressed.jpg',
    //   quality: quality,
    //   minWidth: maxWidth,
    //   minHeight: maxHeight,
    // );
    // return XFile(compressedPath?.path ?? imageFile.path);

    // For now, return original file
    return imageFile;
  }

  // Validate image file
  static Future<bool> validateImage(XFile imageFile) async {
    try {
      // Check file size (max 10MB)
      final fileSize = await imageFile.length();
      if (fileSize > 10 * 1024 * 1024) {
        throw Exception('Image file size must be less than 10MB');
      }

      // Resolve MIME type from header bytes first, then fallback to file name extension
      final bytes = await imageFile.readAsBytes();
      final rawMimeType = lookupMimeType(imageFile.name, headerBytes: bytes);
      final extension = path.extension(imageFile.name).toLowerCase();
      final mimeType = rawMimeType ?? _mimeTypeFromExtension(extension);

      if (mimeType == null || !mimeType.startsWith('image/')) {
        throw Exception('File must be an image');
      }

      // Accept common image formats from mobile devices
      final supportedFormats = [
        'image/jpeg',
        'image/jpg',
        'image/png',
        'image/webp',
        'image/heic',
        'image/heif',
      ];
      if (!supportedFormats.contains(mimeType)) {
        throw Exception(
          'Unsupported image format. Use JPEG, PNG, WebP, HEIC, or HEIF',
        );
      }

      return true;
    } catch (e) {
      throw Exception('Invalid image file: $e');
    }
  }

  static String? _mimeTypeFromExtension(String extension) {
    switch (extension) {
      case '.jpg':
      case '.jpeg':
        return 'image/jpeg';
      case '.png':
        return 'image/png';
      case '.webp':
        return 'image/webp';
      case '.heic':
        return 'image/heic';
      case '.heif':
        return 'image/heif';
      default:
        return null;
    }
  }

  // Generate unique filename
  static String _generateFileName(String originalName) {
    final extension = path.extension(originalName);
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = DateTime.now().microsecondsSinceEpoch.toString().substring(
      10,
    );
    return '${timestamp}_$random$extension';
  }

  // Get image dimensions (optional utility)
  // Note: Requires 'image' package for proper implementation
  // For full implementation, add to pubspec.yaml:
  // image: ^latest_version
  static Future<Map<String, int>> getImageDimensions(XFile imageFile) async {
    try {
      // TODO: Implement using 'image' package
      // Example implementation when package is added:
      // final imageBytes = await imageFile.readAsBytes();
      // final image = decodeImage(imageBytes);
      // if (image != null) {
      //   return {'width': image.width, 'height': image.height};
      // }

      // Fallback: return default dimensions
      return {'width': 800, 'height': 600};
    } catch (e) {
      throw Exception('Failed to get image dimensions: $e');
    }
  }

  static Future<String?> _getMimeType(XFile imageFile) async {
    final bytes = await imageFile.readAsBytes();
    final rawMimeType = lookupMimeType(imageFile.name, headerBytes: bytes);
    final extension = path.extension(imageFile.name).toLowerCase();
    return rawMimeType ?? _mimeTypeFromExtension(extension);
  }

  // Create thumbnail URL (if you have a resize function)
  // Note: Supabase Storage doesn't have built-in image resizing
  // Options for implementation:
  // 1. Use Cloudinary or similar service for image transformation
  // 2. Implement server-side resizing with Cloud Functions
  // 3. Use on-the-fly resizing with a service like ImageKit
  static String getThumbnailUrl(
    String originalUrl, {
    int width = 300,
    int height = 300,
  }) {
    // TODO: Implement using one of the above methods
    // Example with Cloudinary:
    // if (originalUrl.contains('cloudinary')) {
    //   return originalUrl.replaceAll('w_800', 'w_$width')
    //       .replaceAll('h_600', 'h_$height');
    // }

    // For now, return the original URL
    return originalUrl;
  }

  // Initialize storage bucket (call this once during app setup)
  static Future<void> initializeStorage() async {
    try {
      // Check if bucket exists
      final buckets = await _supabase.storage.listBuckets();
      final bucketExists = buckets.any((bucket) => bucket.id == _bucketName);

      if (!bucketExists) {
        // Create bucket with public access
        await _supabase.storage.createBucket(
          _bucketName,
          const BucketOptions(
            public: true,
            allowedMimeTypes: [
              'image/jpeg',
              'image/png',
              'image/webp',
              'image/heic',
              'image/heif',
            ],
            fileSizeLimit: '10MB',
          ),
        );
      }

      // Set up bucket policy for public read access
      await _supabase.storage.updateBucket(
        _bucketName,
        const BucketOptions(public: true),
      );
    } catch (e) {
      throw Exception('Failed to initialize storage: $e');
    }
  }

  // Get storage usage for user
  static Future<Map<String, dynamic>> getStorageUsage(String userId) async {
    try {
      // Get all files for the user
      final files = await _supabase.storage
          .from(_bucketName)
          .list(path: 'items');

      // Calculate total size (Note: file size info from listBucket may be limited)
      int totalSizeBytes = 0;
      int totalFiles = 0;

      for (final file in files) {
        if (file.name.isNotEmpty) {
          totalFiles++;
          // Note: file.metadata might not include size; API may need adjustment
          if (file.metadata != null && file.metadata!.containsKey('size')) {
            totalSizeBytes += (file.metadata!['size'] as int?) ?? 0;
          }
        }
      }

      return {
        'total_files': totalFiles,
        'total_size_bytes': totalSizeBytes,
        'storage_limit_bytes': 100 * 1024 * 1024, // 100MB
      };
    } catch (e) {
      // Fallback on error
      return {
        'total_files': 0,
        'total_size_bytes': 0,
        'storage_limit_bytes': 100 * 1024 * 1024,
        'error': e.toString(),
      };
    }
  }
}
