import 'package:flutter/material.dart';

import '../models/follower_stats.dart';
import '../utils/app_colors.dart';
import '../utils/app_theme.dart';
import 'app_text.dart';
import 'person_avatar.dart';

/// Estatística dos seguidores no painel do admin: as medidas principais em
/// destaque, um gráfico de barras das frequências, o diagrama dos quartis,
/// os valores atípicos e a tabela de frequências (escondida num botão).
class AdminFollowerStatsCard extends StatelessWidget {
  const AdminFollowerStatsCard({super.key, required this.stats});

  final FollowerStats stats;

  static const Color tealColor = Color(0xFF14B8A6);
  static const Color purpleColor = Color(0xFF7C5CFF);

  /// Número com duas casas decimais e vírgula (1,69); os inteiros ficam sem casas (1).
  static String formatNumber(double number) {
    if (number == number.roundToDouble()) return number.toStringAsFixed(0);
    return number.toStringAsFixed(2).replaceAll('.', ',');
  }

  static String formatPercent(double fraction) {
    return '${(fraction * 100).toStringAsFixed(1).replaceAll('.', ',')} %';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardTitle(total: stats.total),
          const SizedBox(height: 16),
          Row(
            children: [
              _Highlight(
                label: 'Média',
                value: formatNumber(stats.mean),
                icon: Icons.functions,
                color: AppColors.primaryLight,
              ),
              const SizedBox(width: 10),
              _Highlight(
                label: 'Mediana',
                value: formatNumber(stats.median),
                icon: Icons.align_horizontal_center,
                color: tealColor,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _Highlight(
                label: 'Moda',
                value: '${stats.mode}',
                icon: Icons.star_rounded,
                color: AppColors.gold,
              ),
              const SizedBox(width: 10),
              _Highlight(
                label: 'Desvio-padrão',
                value: formatNumber(stats.standardDeviation),
                icon: Icons.swap_horiz,
                color: purpleColor,
              ),
            ],
          ),
          const SizedBox(height: 8),
          AppText(
            'Variância: ${formatNumber(stats.variance)}',
            style: const TextStyle(fontSize: 12, color: AppColors.textSubtle),
          ),
          const SizedBox(height: 22),
          const _SectionLabel(
              text: 'Quantos estudantes têm cada número de seguidores'),
          const SizedBox(height: 14),
          _FrequencyChart(stats: stats),
          const SizedBox(height: 24),
          const _SectionLabel(text: 'Quartis e valores atípicos'),
          const SizedBox(height: 14),
          _QuartileDiagram(stats: stats),
          const SizedBox(height: 16),
          _OutlierList(outliers: stats.outliers),
          const SizedBox(height: 8),
          _FrequencyTable(stats: stats),
        ],
      ),
    );
  }
}

/// Título do cartão com um ícone e o número de estudantes.
class _CardTitle extends StatelessWidget {
  const _CardTitle({required this.total});

  final int total;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            gradient: AppColors.primaryGradient,
            borderRadius: BorderRadius.circular(12),
            boxShadow: AppColors.primaryGlow,
          ),
          child: const Icon(Icons.insights, color: Colors.white, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppText(
                'Seguidores por estudante',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Colors.white),
              ),
              AppText('$total estudantes',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textMuted)),
            ],
          ),
        ),
      ],
    );
  }
}

/// Título pequeno de cada parte do cartão.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return AppText(
      text,
      style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary),
    );
  }
}

/// Uma medida em destaque: ícone, valor grande e nome.
class _Highlight extends StatelessWidget {
  const _Highlight(
      {required this.label,
      required this.value,
      required this.icon,
      required this.color});

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color.withAlpha(46), color.withAlpha(10)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withAlpha(70)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 10),
            AppText(
              value,
              style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: Colors.white),
            ),
            AppText(label,
                style:
                    const TextStyle(fontSize: 12, color: AppColors.textMuted)),
          ],
        ),
      ),
    );
  }
}

/// Gráfico de barras: uma barra por número de seguidores, com a altura
/// proporcional ao número de estudantes. A barra da moda fica dourada.
class _FrequencyChart extends StatelessWidget {
  const _FrequencyChart({required this.stats});

  final FollowerStats stats;

  static const double maxBarHeight = 120;

  @override
  Widget build(BuildContext context) {
    int biggestCount = 1;
    for (final row in stats.rows) {
      if (row.absolute > biggestCount) biggestCount = row.absolute;
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final row in stats.rows)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: _Bar(
                row: row,
                height: maxBarHeight * row.absolute / biggestCount,
                isMode: row.value == stats.mode,
              ),
            ),
          ),
      ],
    );
  }
}

/// Uma barra do gráfico com o número de estudantes por cima e o valor por baixo.
class _Bar extends StatelessWidget {
  const _Bar({required this.row, required this.height, required this.isMode});

  final FrequencyRow row;
  final double height;
  final bool isMode;

  @override
  Widget build(BuildContext context) {
    final barGradient = isMode
        ? const LinearGradient(
            colors: [Color(0xFFFFD27A), AppColors.gold],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          )
        : const LinearGradient(
            colors: [AppColors.primaryLight, AppColors.primaryDark],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          );

    return Column(
      children: [
        AppText(
          '${row.absolute}',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: isMode ? AppColors.gold : Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          height: height < 6 ? 6 : height,
          decoration: BoxDecoration(
            gradient: barGradient,
            borderRadius: const BorderRadius.vertical(
                top: Radius.circular(8), bottom: Radius.circular(3)),
          ),
        ),
        const SizedBox(height: 8),
        AppText(
          '${row.value}',
          style: const TextStyle(
              fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
        ),
        AppText(
          AdminFollowerStatsCard.formatPercent(row.relative),
          style: const TextStyle(fontSize: 10, color: AppColors.textSubtle),
        ),
      ],
    );
  }
}

/// Diagrama de extremos e quartis numa linha: a caixa vai de Q1 a Q3, o traço
/// branco é a mediana, a linha vermelha é o limite dos valores atípicos e os
/// pontos dourados são os estudantes atípicos.
class _QuartileDiagram extends StatelessWidget {
  const _QuartileDiagram({required this.stats});

  final FollowerStats stats;

  static const double boxHeight = 26;

  @override
  Widget build(BuildContext context) {
    final firstQuartile = stats.quartiles[0];
    final median = stats.quartiles[1];
    final thirdQuartile = stats.quartiles[2];
    final biggestValue = stats.maxValue == 0 ? 1 : stats.maxValue;

    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;

            // Posição (em píxeis) de um valor na linha que vai de 0 ao maior valor.
            double positionOf(double value) {
              final position = width * value / biggestValue;
              if (position < 0) return 0;
              if (position > width) return width;
              return position;
            }

            final boxStart = positionOf(firstQuartile);
            final boxWidth = positionOf(thirdQuartile) - boxStart;

            return SizedBox(
              height: 40,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Linha de fundo, do 0 ao maior valor.
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 18,
                    child: Container(height: 4, color: AppColors.glassBorder),
                  ),
                  // Caixa de Q1 a Q3.
                  Positioned(
                    left: boxStart,
                    top: 7,
                    child: Container(
                      width: boxWidth < 6 ? 6 : boxWidth,
                      height: boxHeight,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withAlpha(90),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                            color: AppColors.primaryLight, width: 1.5),
                      ),
                    ),
                  ),
                  // Mediana.
                  Positioned(
                    left: positionOf(median) - 1.5,
                    top: 7,
                    child: Container(
                        width: 3, height: boxHeight, color: Colors.white),
                  ),
                  // Limite dos valores atípicos.
                  Positioned(
                    left: positionOf(stats.outlierLimit) - 1,
                    top: 0,
                    child: Container(
                        width: 2, height: 40, color: AppColors.errorBorder),
                  ),
                  // Estudantes atípicos.
                  for (final outlier in stats.outliers)
                    Positioned(
                      left: positionOf(outlier.followers.toDouble()) - 7,
                      top: 13,
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: AppColors.gold,
                          shape: BoxShape.circle,
                          border:
                              Border.all(color: AppColors.surface, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 6),
        // Escala de 0 ao maior valor.
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (int value = 0; value <= biggestValue; value++)
              AppText('$value',
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.textSubtle)),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _Legend(
                color: AppColors.primaryLight,
                text:
                    'Q1 = ${AdminFollowerStatsCard.formatNumber(firstQuartile)}'),
            _Legend(
                color: Colors.white,
                text:
                    'Mediana = ${AdminFollowerStatsCard.formatNumber(median)}'),
            _Legend(
                color: AppColors.primaryLight,
                text:
                    'Q3 = ${AdminFollowerStatsCard.formatNumber(thirdQuartile)}'),
            _Legend(
              color: AppColors.errorBorder,
              text:
                  'Limite = ${AdminFollowerStatsCard.formatNumber(stats.outlierLimit)}',
            ),
          ],
        ),
      ],
    );
  }
}

/// Etiqueta da legenda: uma bolinha da cor e o texto.
class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.text});

  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
          color: AppColors.glass, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          AppText(text,
              style: const TextStyle(
                  fontSize: 12, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

/// Os estudantes com um número de seguidores atípico, com a foto de cada um.
class _OutlierList extends StatelessWidget {
  const _OutlierList({required this.outliers});

  final List<Outlier> outliers;

  @override
  Widget build(BuildContext context) {
    if (outliers.isEmpty) {
      return const AppText(
        'Não há valores atípicos.',
        style: TextStyle(fontSize: 13, color: AppColors.textMuted),
      );
    }

    return Column(
      children: [
        for (final outlier in outliers)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.gold.withAlpha(18),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.gold.withAlpha(60)),
            ),
            child: Row(
              children: [
                PersonAvatar(
                    name: outlier.name, photoUrl: outlier.photoUrl, radius: 18),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        outlier.name,
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Colors.white),
                      ),
                      const AppText('Valor atípico',
                          style: TextStyle(
                              fontSize: 11, color: AppColors.textMuted)),
                    ],
                  ),
                ),
                AppText(
                  '${outlier.followers} seguidores',
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.gold),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Tabela de frequências (x, nᵢ, fᵢ, Nᵢ), que abre ao tocar.
class _FrequencyTable extends StatelessWidget {
  const _FrequencyTable({required this.stats});

  final FollowerStats stats;

  @override
  Widget build(BuildContext context) {
    const headerStyle = TextStyle(
        fontSize: 13, fontWeight: FontWeight.w800, color: Colors.white);
    const cellStyle = TextStyle(fontSize: 13, color: AppColors.textMuted);

    Widget cell(String text, TextStyle style) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: AppText(text, style: style),
      );
    }

    return Theme(
      // Tira as linhas que o ExpansionTile põe por cima e por baixo.
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 4),
        iconColor: AppColors.link,
        collapsedIconColor: AppColors.link,
        title: const AppText(
          'Ver tabela de frequências',
          style: TextStyle(
              fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.link),
        ),
        children: [
          Table(
            border: TableBorder.all(color: AppColors.surfaceBorder),
            children: [
              TableRow(
                decoration: const BoxDecoration(color: AppColors.glass),
                children: [
                  cell('x', headerStyle),
                  cell('nᵢ', headerStyle),
                  cell('fᵢ', headerStyle),
                  cell('Nᵢ', headerStyle),
                ],
              ),
              for (final row in stats.rows)
                TableRow(
                  children: [
                    cell('${row.value}', cellStyle),
                    cell('${row.absolute}', cellStyle),
                    cell(AdminFollowerStatsCard.formatPercent(row.relative),
                        cellStyle),
                    cell('${row.cumulative}', cellStyle),
                  ],
                ),
              TableRow(
                decoration: const BoxDecoration(color: AppColors.glass),
                children: [
                  cell('Total', headerStyle),
                  cell('${stats.total}', headerStyle),
                  cell('100 %', headerStyle),
                  cell('', headerStyle),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
