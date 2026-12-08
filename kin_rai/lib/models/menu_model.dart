class MenuModel {
  final int id;
  final String name;
  final int calories;
  final double protein;
  final double fat;
  final double carbs;
  final double sodium;
  final double sugar;
  final double fibre;
  final double calcium;
  final double phos;
  final double magne;
  final double potas;
  final double iron;
  final double omega3;
  final double cholesterol;
  final String imageUrl;
  final int recommendLevel;
  final String status;
  final String createdBy;

  MenuModel({
    required this.id,
    required this.name,
    required this.calories,
    required this.protein,
    required this.fat,
    required this.carbs,
    required this.sodium,
    required this.sugar,
    required this.fibre,
    required this.calcium,
    required this.phos,
    required this.magne,
    required this.potas,
    required this.iron,
    required this.omega3,
    required this.cholesterol,
    required this.imageUrl,
    this.recommendLevel = 3,
    this.status = 'approved',
    this.createdBy = '',
  });

  factory MenuModel.fromJson(Map<String, dynamic> json) {
    double toDouble(dynamic value) {
      if (value == null) return 0.0;
      return double.tryParse(value.toString()) ?? 0.0;
    }

    return MenuModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      name: json['name']?.toString() ?? 'ไม่มีชื่อเมนู',
      calories: int.tryParse(json['calories']?.toString() ?? '0') ?? 0,
      protein: toDouble(json['protein']?.toString() ?? '0') ?? 0.0,
      fat: toDouble(json['fat']?.toString() ?? '0') ?? 0.0,
      carbs: toDouble(json['carbs']?.toString() ?? '0') ?? 0.0,
      sodium: toDouble(json['sodium']?.toString() ?? '0') ?? 0.0,
      sugar: toDouble(json['sugar']?.toString() ?? '0') ?? 0.0,
      fibre: toDouble(json['fibre']?.toString() ?? '0') ?? 0.0,
      calcium: toDouble(json['calcium']?.toString() ?? '0') ?? 0.0,
      phos: toDouble(json['phos']?.toString() ?? '0') ?? 0.0,
      magne: toDouble(json['magnesium']?.toString() ?? '0') ?? 0.0,
      potas: toDouble(json['potassium']?.toString() ?? '0') ?? 0.0,
      iron: toDouble(json['iron']?.toString() ?? '0') ?? 0.0,
      omega3: toDouble(json['omega3']?.toString() ?? '0') ?? 0.0,
      cholesterol: toDouble(json['cholesterol']?.toString() ?? '0') ?? 0.0,
      imageUrl:
          json['imageUrl']?.toString() ??
          json['image_url']?.toString() ??
          'assets/images/default.png',
      status: json['status'] ?? 'pending',
      createdBy: json['created_by']?.toString() ?? '',
    );
  }
}
