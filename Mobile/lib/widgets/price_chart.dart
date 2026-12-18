import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shamsi_date/shamsi_date.dart';
import '../services/market_service.dart';

class _ChartPoint {
  final DateTime date;
  final double price;

  const _ChartPoint({
    required this.date,
    required this.price,
  });
}

class PriceChart extends StatefulWidget {
  final String asset;
  final Color accent;
  final bool isEnglish;

  const PriceChart({
    super.key,
    required this.asset,
    required this.accent,
    required this.isEnglish,
  });

  @override
  State<PriceChart> createState() => _PriceChartState();
}

class _PriceChartState extends State<PriceChart> {
  late Future<Map<String, dynamic>> historyFuture;

  int selectedRange = 4;

  bool get en => widget.isEnglish;

  String tr(String fa, String english) => en ? english : fa;

  List<String> get ranges => [
    tr('۷ روز', '7 Days'),
    tr('۳۰ روز', '30 Days'),
    tr('۹۰ روز', '90 Days'),
    tr('۱ سال', '1 Year'),
    tr('همه', 'All'),
  ];

  @override
  void initState() {
    super.initState();
    historyFuture = MarketService.getHistory(widget.asset);
  }

  void retry() {
    setState(() {
      historyFuture = MarketService.getHistory(widget.asset);
    });
  }

  List<_ChartPoint> parsePoints(List<dynamic> rawPoints) {
    final result = <_ChartPoint>[];

    for (final point in rawPoints) {
      if (point is! List || point.length < 2) continue;

      final date = DateTime.tryParse(point[0].toString());
      final price = point[1];

      if (date == null || price is! num) continue;

      result.add(
        _ChartPoint(
          date: date,
          price: price.toDouble(),
        ),
      );
    }

    result.sort((a, b) => a.date.compareTo(b.date));
    return result;
  }

  List<_ChartPoint> filterPoints(List<_ChartPoint> points) {
    if (selectedRange == 4) return points;

    final days = [7, 30, 90, 365][selectedRange];
    final startDate = DateTime.now().subtract(Duration(days: days));

    return points.where((point) {
      return !point.date.isBefore(startDate);
    }).toList();
  }

  List<_ChartPoint> downsample(List<_ChartPoint> points) {
    const maxPoints = 300;

    if (points.length <= maxPoints) return points;

    final result = <_ChartPoint>[];
    final step = (points.length - 1) / (maxPoints - 1);

    for (var i = 0; i < maxPoints; i++) {
      final index = (i * step).round();
      result.add(points[index]);
    }

    return result;
  }

  String formatPrice(double value) {
    return NumberFormat('#,##0.##', 'en_US').format(value);
  }

  String formatDate(DateTime date) {
    if (en) {
      return '${date.year}/${_two(date.month)}/${_two(date.day)}';
    }

    final jalali = Jalali.fromDateTime(date);
    return '${jalali.year}/${_two(jalali.month)}/${_two(jalali.day)}';
  }

  String _two(int value) => value.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: historyFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return SizedBox(
            height: 280,
            child: Center(
              child: CircularProgressIndicator(color: widget.accent),
            ),
          );
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return SizedBox(
            height: 280,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.cloud_off_rounded,
                    color: Colors.white54,
                    size: 35,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    tr(
                      'دریافت تاریخچه ناموفق بود',
                      'Failed to load price history',
                    ),
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: retry,
                    icon: Icon(Icons.refresh, color: widget.accent),
                    label: Text(
                      tr('تلاش مجدد', 'Try again'),
                      style: TextStyle(color: widget.accent),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final rawPoints = snapshot.data!['points'] as List;
        final allPoints = parsePoints(rawPoints);
        final filteredPoints = filterPoints(allPoints);

        if (filteredPoints.isEmpty) {
          return SizedBox(
            height: 250,
            child: Center(
              child: Text(
                tr(
                  'اطلاعاتی برای این بازه وجود ندارد',
                  'No data available for this period',
                ),
                style: const TextStyle(color: Colors.white70),
              ),
            ),
          );
        }

        final points = downsample(filteredPoints);
        final spots = <FlSpot>[];

        for (var i = 0; i < points.length; i++) {
          spots.add(FlSpot(i.toDouble(), points[i].price));
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildRangeSelector(),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _dateLabel(formatDate(filteredPoints.first.date)),
                _dateLabel(formatDate(filteredPoints.last.date)),
              ],
            ),
            const SizedBox(height: 25),
            SizedBox(
              height: 250,
              child: LineChart(
                LineChartData(
                  minX: 0,
                  maxX: (points.length - 1).toDouble(),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (value) {
                      return FlLine(
                        color: Theme.of(context)
                            .dividerColor
                            .withValues(alpha: 0.3),
                        strokeWidth: 1,
                      );
                    },
                  ),
                  borderData: FlBorderData(show: false),
                  lineTouchData: LineTouchData(
                    handleBuiltInTouches: true,
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipItems: (touchedSpots) {
                        return touchedSpots.map((spot) {
                          final index = spot.x.toInt();

                          if (index < 0 || index >= points.length) {
                            return null;
                          }

                          final point = points[index];

                          return LineTooltipItem(
                            '${formatDate(point.date)}\n${formatPrice(spot.y)}',
                            const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          );
                        }).toList();
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 55,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            compactPrice(value),
                            style: TextStyle(
                              color: Theme.of(context).hintColor,
                              fontSize: 9,
                            ),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        interval: (points.length / 4)
                            .ceilToDouble()
                            .clamp(1, double.infinity)
                            .toDouble(),
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();

                          if (index < 0 || index >= points.length) {
                            return const SizedBox.shrink();
                          }

                          final date = points[index].date;

                          final label = en
                              ? '${_two(date.month)}/${_two(date.day)}'
                              : () {
                            final jalali = Jalali.fromDateTime(date);
                            return '${_two(jalali.month)}/${_two(jalali.day)}';
                          }();

                          return SideTitleWidget(
                            meta: meta,
                            child: Text(
                              label,
                              style: TextStyle(
                                color: Theme.of(context).hintColor,
                                fontSize: 9,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      curveSmoothness: 0.2,
                      barWidth: 2.5,
                      color: widget.accent,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            widget.accent.withValues(alpha: 0.25),
                            widget.accent.withValues(alpha: 0.01),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                duration: const Duration(milliseconds: 350),
              ),
            ),
            const SizedBox(height: 15),
            Center(
              child: Text(
                tr(
                  '${filteredPoints.length} نقطه اطلاعاتی',
                  '${filteredPoints.length} data points',
                ),
                style: TextStyle(
                  color: Theme.of(context).hintColor,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildRangeSelector() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(ranges.length, (index) {
          final selected = selectedRange == index;

          return GestureDetector(
            onTap: () {
              setState(() => selectedRange = index);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(left: 7),
              padding: const EdgeInsets.symmetric(
                horizontal: 15,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: selected
                    ? widget.accent
                    : Theme.of(context).dividerColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Text(
                ranges[index],
                style: TextStyle(
                  color: selected ? Colors.black : Theme.of(context).hintColor,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _dateLabel(String date) {
    return Text(
      date,
      style: TextStyle(
        color: Theme.of(context).hintColor,
        fontSize: 10,
      ),
    );
  }

  String compactPrice(double value) {
    if (value.abs() >= 1000000000) {
      return '${(value / 1000000000).toStringAsFixed(1)}B';
    }

    if (value.abs() >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    }

    if (value.abs() >= 1000) {
      return '${(value / 1000).toStringAsFixed(0)}K';
    }

    return value.toStringAsFixed(0);
  }
}