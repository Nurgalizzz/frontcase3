import 'package:flutter/material.dart';

/// Города подборки на главной. Фото — Wikimedia Commons (assets/ATTRIBUTION.md).
class CityInfo {
  const CityInfo(this.name, this.tagline, this.category, this.image, {this.banner});
  final String name;
  final String tagline;
  final String category;
  final String image;

  /// Широкое фото для баннера (если отличается от карточки).
  final String? banner;
}

const cities = [
  CityInfo('Москва', 'Город для новых открытий', 'Города', 'assets/images/moscow.jpg',
      banner: 'assets/images/moscow_kremlin.jpg'),
  CityInfo('Санкт-Петербург', 'Белые ночи и разводные мосты', 'Города', 'assets/images/spb.jpg'),
  CityInfo('Сочи', 'Море, закаты и горы рядом', 'Море', 'assets/images/sochi.jpg'),
  CityInfo('Казань', 'Кремль на берегу Казанки', 'Города', 'assets/images/kazan.jpg'),
  CityInfo('Калининград', 'Балтика и остров Канта', 'Море', 'assets/images/kaliningrad.jpg'),
  CityInfo('Иркутск', 'Байкал в часе пути', 'Горы', 'assets/images/baikal.jpg'),
];

CityInfo cityFor(String name) => cities.firstWhere(
      (c) => c.name.toLowerCase() == name.trim().toLowerCase(),
      orElse: () => const CityInfo('', '', '', 'assets/images/moscow_kremlin.jpg'),
    );

/// Фото города со скруглением; [banner] — широкий кадр.
class CityPhoto extends StatelessWidget {
  const CityPhoto({
    super.key,
    required this.city,
    this.height = 140,
    this.width,
    this.radius = 20,
    this.banner = false,
    this.child,
  });

  final CityInfo city;
  final double height;
  final double? width;
  final double radius;
  final bool banner;
  final Widget? child;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: SizedBox(
          height: height,
          width: width,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(banner ? (city.banner ?? city.image) : city.image, fit: BoxFit.cover),
              ?child,
            ],
          ),
        ),
      );
}
