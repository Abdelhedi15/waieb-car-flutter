import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/vehicle.dart';
import '../config/api_config.dart';
import 'auth_service.dart';

class VehicleService {
  static List<Vehicle> _cache = [];

  static Map<String, dynamic> _mapFields(Map<String, dynamic> j) {
    String imageUrl = '';
    final photo = j['photo']?.toString() ?? '';
    if (photo.isNotEmpty) {
      imageUrl =
          photo.startsWith('http') ? photo : '${ApiConfig.baseUrl}$photo';
    }
    if (imageUrl.isEmpty) {
      imageUrl = _brandPhoto((j['marque'] ?? '').toString().toLowerCase());
    }
    return {
      'id': j['id'] ?? 0,
      'marque': j['marque'] ?? '',
      'modele': j['modele'] ?? '',
      'immatriculation': j['immatriculation'] ?? '',
      'annee': j['annee'] ?? 2020,
      'couleur': j['couleur'] ?? '',
      'couleurs_disponibles': [],
      'prix_journalier': j['prix_journalier'] ?? '0',
      'prix_haute_saison': j['prix_haute_saison'],
      'prix_tres_haute_saison': j['prix_tres_haute_saison'],
      // ── statut comes directly from Django — no override
      'statut': j['statut'] ?? 'disponible',
      'carrosserie': j['etat_carrosserie'] ?? '',
      'places': j['nombre_places'] ?? 5,
      'vitesse_max': 180,
      'carburant': j['type_carburant'] ?? 'essence',
      'image_url': imageUrl,
      'photos': imageUrl.isNotEmpty ? [imageUrl] : [],
      'description': '',
    };
  }

  /// Fetch ALL vehicles from Django (including loué/maintenance)
  static Future<List<Vehicle>> getVehiclesAsync() async {
    try {
      final response = await http
          .get(
            Uri.parse(ApiConfig.vehicles),
            headers: AuthService.authHeaders,
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        _cache = data.map((j) => Vehicle.fromJson(_mapFields(j))).toList();
        return _cache;
      }
    } catch (e) {
      print('[VehicleService] getVehiclesAsync error: $e');
    }
    return _cache;
  }

  /// Fetch only AVAILABLE vehicles for a date range
  static Future<List<Vehicle>> getAvailableVehicles(
      String dateDebut, String dateFin) async {
    try {
      final url =
          '${ApiConfig.vehicles}available/?date_debut=$dateDebut&date_fin=$dateFin';
      final response = await http
          .get(
            Uri.parse(url),
            headers: AuthService.authHeaders,
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        final vehicles =
            data.map((j) => Vehicle.fromJson(_mapFields(j))).toList();
        // Update cache with fresh statut info
        for (final v in vehicles) {
          final idx = _cache.indexWhere((c) => c.id == v.id);
          if (idx != -1) _cache[idx] = v;
        }
        return vehicles;
      }
    } catch (e) {
      print('[VehicleService] getAvailableVehicles error: $e');
    }
    return _cache.where((v) => v.statut == 'disponible').toList();
  }

  /// Sync version — returns cache (populated by getVehiclesAsync)
  static List<Vehicle> getVehicles() => _cache;

  static String _brandPhoto(String brand) {
    const photos = {
      'renault':
          'https://images.unsplash.com/photo-1609521263047-f8f205293f24?w=400&q=80',
      'peugeot':
          'https://images.unsplash.com/photo-1626668893632-6f3a4466d22f?w=400&q=80',
      'volkswagen':
          'https://images.unsplash.com/photo-1541899481282-d53bffe3c35d?w=400&q=80',
      'toyota':
          'https://images.unsplash.com/photo-1621007947382-bb3c3994e3fb?w=400&q=80',
      'hyundai':
          'https://images.unsplash.com/photo-1629897048514-3dd7414fe72a?w=400&q=80',
      'dacia':
          'https://images.unsplash.com/photo-1550355291-bbee04a92027?w=400&q=80',
      'kia':
          'https://images.unsplash.com/photo-1617788138017-80ad40651399?w=400&q=80',
      'seat':
          'https://images.unsplash.com/photo-1492144534655-ae79c964c9d7?w=400&q=80',
      'ford':
          'https://images.unsplash.com/photo-1544636331-e26879cd4d9b?w=400&q=80',
      'skoda':
          'https://images.unsplash.com/photo-1511919884226-fd3cad34687c?w=400&q=80',
      'mercedes':
          'https://images.unsplash.com/photo-1618843479313-40f8afb4b4d8?w=400&q=80',
      'bmw':
          'https://images.unsplash.com/photo-1555215695-3004980ad54e?w=400&q=80',
      'audi':
          'https://images.unsplash.com/photo-1606664515524-ed2f786a0bd6?w=400&q=80',
      'honda':
          'https://images.unsplash.com/photo-1580273916550-e323be2ae537?w=400&q=80',
      'nissan':
          'https://images.unsplash.com/photo-1609752048693-9e763e84b3f2?w=400&q=80',
      'mazda':
          'https://images.unsplash.com/photo-1544636331-e26879cd4d9b?w=400&q=80',
      'fiat':
          'https://images.unsplash.com/photo-1503376780353-7e6692767b70?w=400&q=80',
      'opel':
          'https://images.unsplash.com/photo-1549924231-f129b911e442?w=400&q=80',
      'citroen':
          'https://images.unsplash.com/photo-1503376780353-7e6692767b70?w=400&q=80',
      'jeep':
          'https://images.unsplash.com/photo-1558618666-fcd25c85cd64?w=400&q=80',
    };
    return photos[brand] ??
        'https://images.unsplash.com/photo-1503376780353-7e6692767b70?w=400&q=80';
  }
}
