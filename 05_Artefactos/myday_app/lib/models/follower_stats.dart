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

/// Um estudante com um número de seguidores atípico.
class Outlier {
  Outlier({required this.name, required this.followers, this.photoUrl});

  factory Outlier.fromJson(Map<String, dynamic> json) {
    return Outlier(
      name: json['nome'] as String,
      followers: json['seguidores'] as int,
      photoUrl: json['foto'] as String?,
    );
  }

  final String name;
  final int followers;
  final String? photoUrl;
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
    required this.outlierLimit,
    required this.outliers,
  });

  factory FollowerStats.fromJson(Map<String, dynamic> json) {
    return FollowerStats(
      total: json['total'] as int,
      rows: [
        for (final row in json['tabela'] as List<dynamic>)
          FrequencyRow.fromJson(row as Map<String, dynamic>),
      ],
      mean: (json['media'] as num).toDouble(),
      median: (json['mediana'] as num).toDouble(),
      mode: json['moda'] as int,
      variance: (json['variancia'] as num).toDouble(),
      standardDeviation: (json['desvioPadrao'] as num).toDouble(),
      quartiles: [
        for (final value in json['quartis'] as List<dynamic>)
          (value as num).toDouble()
      ],
      outlierLimit: (json['limiteAtipicos'] as num).toDouble(),
      outliers: [
        for (final outlier in json['atipicos'] as List<dynamic>)
          Outlier.fromJson(outlier as Map<String, dynamic>),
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

  /// Acima deste valor um número de seguidores é atípico (Q3 + 1,5 × (Q3 − Q1)).
  final double outlierLimit;

  /// Estudantes com um número de seguidores atípico.
  final List<Outlier> outliers;

  /// O maior número de seguidores que algum estudante tem.
  int get maxValue => rows.isEmpty ? 0 : rows.last.value;
}
