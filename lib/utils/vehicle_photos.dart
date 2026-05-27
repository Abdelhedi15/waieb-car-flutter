// ── Fichier: lib/utils/vehicle_photos.dart
// Photos permanentes par immatriculation (imgbb)

const Map<String, String> kVehiclePhotos = {
  '240TN5082': 'https://i.ibb.co/FZmVWK6/vec1.jpg',   // VW Polo blanc
  '259TN5651': 'https://i.ibb.co/F4SbDBMM/vec2.jpg',   // Kia Picanto blanc
  '243TN1422': 'https://i.ibb.co/gbw2JtTH/vec3.jpg',   // Skoda Fabia gris
  '236TN5648': 'https://i.ibb.co/0RJ31jBB/vec4.jpg',   // Kia Rio noir
  '234TN2126': 'https://i.ibb.co/prkyKtjv/vec5.jpg',   // Kia Picanto gris
  '244TN7005': 'https://i.ibb.co/P81vS80/vec6.jpg',    // SEAT Ibiza gris
  '251TN1694': 'https://i.ibb.co/5WBKGTGL/vec7.jpg',   // SEAT Ibiza noir
  '252TN3310': 'https://i.ibb.co/9kNtVZGB/vec8.png',   // Renault Clio
  '253TN4421': 'https://i.ibb.co/jvRzYcDB/vec9.png',   // Peugeot 208
  '254TN6632': 'https://i.ibb.co/hxvysSY4/vec10.png',  // Dacia Sandero
  '255TN7743': 'https://i.ibb.co/dsfz2VnP/vec11.png',  // Hyundai i10
  '256TN8854': 'https://i.ibb.co/35ccmkFY/vec12.jpg',  // Toyota Yaris
};

String getVehiclePhoto(String immatriculation, {String? fallbackUrl}) {
  return kVehiclePhotos[immatriculation] ??
      fallbackUrl ??
      'https://images.unsplash.com/photo-1503376780353-7e6692767b70?w=500&q=80';
}
