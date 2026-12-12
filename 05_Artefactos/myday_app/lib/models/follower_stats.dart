/// Uma linha da tabela de frequências: um valor e as suas frequências.
class FrequencyRow {
  FrequencyRow({
    required this.value,
    required this.absolute,
    required this.relative,
    required this.cumulative,
  });

  factory FrequencyRow.fromJson(Map<String, dynamic> json) {
    return FrequencyRow(
      value: json['valor'] as int,
      absolute: json['absoluta'] as int,
      relative: (json['relativa'] as num).toDouble(),
      cumulative: json['acumulada'] as int,
    );
  }

  /// O valor (x): número de seguidores.
  final int value;

  /// Quantos estudantes têm esse valor (nᵢ).
  final int absolute;

  /// Parte do total, entre 0 e 1 (fᵢ).
  final double relative;

  /// Soma das frequências absolutas até este valor (Nᵢ).
  final int cumulative;
}

/// Estatística do número de seguidores por estudante, calculada pela API.
class FollowerStats {
  FollowerStats({
    required this.total,
    required this.rows,
    required this.mean,
    required this.median,
    required this.mode,
    required this.variance,
    required this.standardDeviation,
    required this.quartiles,
    required this.outliers,
  });

  factory FollowerStats.fromJson(Map<String, dynamic> json) {
    return FollowerStats(
      total: json['total'] as int,
      rows: [
        for (final row in json['tabela'] as List<dynamic>) FrequencyRow.fromJson(row as Map<String, dynamic>),
      ],
      mean: (json['media'] as num).toDouble(),
      median: (json['mediana'] as num).toDouble(),
      mode: json['moda'] as int,
      variance: (json['variancia'] as num).toDouble(),
      standardDeviation: (json['desvioPadrao'] as num).toDouble(),
      quartiles: [for (final value in json['quartis'] as List<dynamic>) (value as num).toDouble()],
      outliers: [
        for (final outlier in json['atipicos'] as List<dynamic>) (outlier as Map<String, dynamic>)['nome'] as String,
      ],
    );
  }

  /// Número de estudantes (n).
  final int total;
  final List<FrequencyRow> rows;
  final double mean;
  final double median;
  final int mode;
  final double variance;
  final double standardDeviation;

  /// Q1, Q2 e Q3.
  final List<double> quartiles;

  /// Nomes dos estudantes com um número de seguidores atípico.
  final List<String> outliers;
}
