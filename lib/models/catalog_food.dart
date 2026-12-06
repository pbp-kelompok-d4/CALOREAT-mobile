class CatalogFood {
  const CatalogFood({
    required this.code,
    required this.nama,
    required this.merek,
    required this.gambar,
    required this.nutriscore,
    required this.kcal,
    required this.protein,
    required this.karbo,
    required this.lemak,
    required this.serat,
    required this.gula,
    required this.vitamin,
    required this.mineral,
  });

  factory CatalogFood.fromJson(Map<String, dynamic> json) {
    double? readDouble(String key) => (json[key] as num?)?.toDouble();

    List<String> readStringList(String key) {
      final raw = json[key];
      if (raw is List) {
        final result = <String>[];
        for (int i = 0; i < raw.length; i++) {
          result.add(raw[i].toString());
        }
        return result;
      }
      return const [];
    }

    return CatalogFood(
      code: json['code'] as String? ?? '',
      nama: json['nama'] as String? ?? '',
      merek: json['merek'] as String? ?? '',
      gambar: json['gambar'] as String?,
      nutriscore: json['nutriscore'] as String? ?? '',
      kcal: readDouble('kcal'),
      protein: readDouble('protein'),
      karbo: readDouble('karbo'),
      lemak: readDouble('lemak'),
      serat: readDouble('serat'),
      gula: readDouble('gula'),
      vitamin: readStringList('vitamin'),
      mineral: readStringList('mineral'),
    );
  }

  final String code;
  final String nama;
  final String merek;
  final String? gambar;
  final String nutriscore;
  final double? kcal;
  final double? protein;
  final double? karbo;
  final double? lemak;
  final double? serat;
  final double? gula;
  final List<String> vitamin;
  final List<String> mineral;
}

class CatalogResponse {
  const CatalogResponse({
    required this.status,
    required this.query,
    required this.page,
    required this.totalPages,
    required this.hasNext,
    required this.hasPrevious,
    required this.total,
    required this.results,
  });

  factory CatalogResponse.fromJson(Map<String, dynamic> json) {
    final rawResults = json['results'] as List<dynamic>? ?? const [];
    final parsedResults = <CatalogFood>[];
    for (int i = 0; i < rawResults.length; i++) {
      final item = rawResults[i];
      if (item is Map<String, dynamic>) {
        parsedResults.add(CatalogFood.fromJson(item));
      }
    }

    return CatalogResponse(
      status: json['status'] as String? ?? 'success',
      query: json['query'] as String? ?? '',
      page: (json['page'] as num?)?.toInt() ?? 1,
      totalPages: (json['total_pages'] as num?)?.toInt() ?? 1,
      hasNext: json['has_next'] == true,
      hasPrevious: json['has_previous'] == true,
      total: (json['total'] as num?)?.toInt() ?? 0,
      results: parsedResults,
    );
  }

  final String status;
  final String query;
  final int page;
  final int totalPages;
  final bool hasNext;
  final bool hasPrevious;
  final int total;
  final List<CatalogFood> results;
}
