import 'package:app/Constants/color.dart';
import 'package:app/Controller/mood_controller.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../Constants/assets.dart';

class ChartView extends StatefulWidget {
  const ChartView({super.key});

  @override
  State<ChartView> createState() => _ChartViewState();
}

class _ChartViewState extends State<ChartView> {
  @override
  void initState() {
    super.initState();
    // Debug logging to help identify data issues
    WidgetsBinding.instance.addPostFrameCallback((_) {
      print('Mood data length: ${MoodController.to.mood.length}');
      print('Mood data details: ${MoodController.to.mood}');
    });
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<MoodController>(builder: (cntrlr) {
      print('Chart rebuilding, mood data length: ${cntrlr.mood.length}');
      
      return Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: RichText(
            text: TextSpan(
                style: Theme.of(context).textTheme.headlineSmall,
                children: [
                  TextSpan(text: 'Your '.tr),
                  TextSpan(
                      text: 'MOODWEEK'.tr,
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall!
                          .copyWith(color: AppColors.primary)),
                ]),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(50),
            child: Row(
              children: List.generate(3, (index) {
                return Expanded(
                  child: InkWell(
                    onTap: () {
                      cntrlr.selectedIndex = index;
                      cntrlr.update();
                      cntrlr.onTap(index);
                    },
                    child: Container(
                      height: 50,
                      margin: const EdgeInsets.all(5),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        color: cntrlr.selectedIndex == index
                            ? AppColors.primary
                            : AppColors.white,
                      ),
                      child: Text(
                        cntrlr.heading[index].tr,
                        style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                              fontWeight: FontWeight.w700,
                              color: cntrlr.selectedIndex == index
                                  ? AppColors.white
                                  : AppColors.black,
                            ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.only(
                    left: MediaQuery.sizeOf(context).width * 0.07),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: List.generate(AppAssets().mood.length, (index) {
                    String mood = AppAssets().mood[index]['mood'];
                    String image = AppAssets().mood[index]['image'];
                    return Column(
                      children: [
                        SvgPicture.asset(image, width: 50, height: 50),
                        const SizedBox(height: 10),
                        Text(mood.tr,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 10))
                      ],
                    );
                  }),
                ),
              ),
              const SizedBox(height: 30),
              cntrlr.isLoadingMood
                  ? const Center(child: CircularProgressIndicator())
                  : cntrlr.moodErrorMsg != null
                      ? Center(child: Text(cntrlr.moodErrorMsg!))
                      : cntrlr.mood.isEmpty
                          ? Center(
                              child: Text(
                                'No mood data available'.tr,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            )
                          : _buildMoodChart(context, cntrlr),
              SizedBox(
                height: MediaQuery.sizeOf(context).height * 0.2,
                child: Center(
                  child: AutoSizeText(
                    "Visible psychological pulsation".tr,
                    maxLines: 1,
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildMoodChart(BuildContext context, MoodController controller) {
    return Container(
      height: 300,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Text(
          //   'Mood Distribution',
          //   style: Theme.of(context).textTheme.titleLarge,
          // ),
          const SizedBox(height: 20),
          Expanded(
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: 100,
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        int index = value.toInt();
                        if (index < 0 || index >= controller.mood.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(
                            '${controller.mood[index].mood}'.tr,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        );
                      },
                      reservedSize: 30,
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        if (value % 20 != 0) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: Text(
                            '${value.toInt()}%',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        );
                      },
                      reservedSize: 30,
                    ),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                gridData: FlGridData(
                  show: true,
                  horizontalInterval: 20,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: Colors.grey.withOpacity(0.3),
                      strokeWidth: 1,
                    );
                  },
                ),
                borderData: FlBorderData(
                  show: false,
                ),
                barGroups: List.generate(
                  controller.mood.length,
                  (index) {
                    final moodData = controller.mood[index];
                    // Handle potentially null percentage with null safety
                    final percentage = moodData.percentage?.toDouble() ?? 0.0;
                    return BarChartGroupData(
                      x: index,
                      barRods: [
                        BarChartRodData(
                          toY: percentage,
                          color: AppColors.primary,
                          width: 40,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                          // Add label on top of the bar
                          backDrawRodData: BackgroundBarChartRodData(
                            show: true,
                            toY: 100,
                            color: Colors.grey.withOpacity(0.1),
                          ),
                        ),
                      ],
                      // Show percentage value above each bar
                      showingTooltipIndicators: [0],
                    );
                  },
                ),
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    tooltipPadding: const EdgeInsets.all(8),
                    tooltipMargin: 8,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final moodData = controller.mood[groupIndex];
                      return BarTooltipItem(
                        '${(moodData.percentage ?? 0).toStringAsFixed(1)}%',
                        const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
// import 'package:app/Constants/color.dart';
// import 'package:app/Controller/mood_controller.dart';
// import 'package:auto_size_text/auto_size_text.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_svg/flutter_svg.dart';
// import 'package:get/get.dart';
// import 'package:syncfusion_flutter_charts/charts.dart';
// import '../../Constants/assets.dart';

// class ChartView extends StatefulWidget {
//   const ChartView({super.key});

//   @override
//   State<ChartView> createState() => _ChartViewState();
// }

// class _ChartViewState extends State<ChartView> {
//   @override
//   void initState() {
//     super.initState();
//     Debug logging to help identify data issues
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       print('Mood data length: ${MoodController.to.mood.length}');
//       print('Mood data details: ${MoodController.to.mood}');
//     });
//   }

//   @override
//   Widget build(BuildContext context) {
//     return GetBuilder<MoodController>(builder: (cntrlr) {
//       print('Chart rebuilding, mood data length: ${cntrlr.mood.length}');
      
//       return Scaffold(
//         appBar: AppBar(
//           automaticallyImplyLeading: false,
//           title: RichText(
//             text: TextSpan(
//                 style: Theme.of(context).textTheme.headlineSmall,
//                 children: [
//                   TextSpan(text: 'Your '.tr),
//                   TextSpan(
//                       text: 'MOODWEEK'.tr,
//                       style: Theme.of(context)
//                           .textTheme
//                           .headlineSmall!
//                           .copyWith(color: AppColors.primary)),
//                 ]),
//           ),
//           bottom: PreferredSize(
//             preferredSize: const Size.fromHeight(50),
//             child: Row(
//               children: List.generate(3, (index) {
//                 return Expanded(
//                   child: InkWell(
//                     onTap: () {
//                       cntrlr.selectedIndex = index;
//                       cntrlr.update();
//                       cntrlr.onTap(index);
//                     },
//                     child: Container(
//                       height: 50,
//                       margin: const EdgeInsets.all(5),
//                       alignment: Alignment.center,
//                       decoration: BoxDecoration(
//                         borderRadius: BorderRadius.circular(20),
//                         color: cntrlr.selectedIndex == index
//                             ? AppColors.primary
//                             : AppColors.white,
//                       ),
//                       child: Text(
//                         cntrlr.heading[index].tr,
//                         style: Theme.of(context).textTheme.bodyMedium!.copyWith(
//                               fontWeight: FontWeight.w700,
//                               color: cntrlr.selectedIndex == index
//                                   ? AppColors.white
//                                   : AppColors.black,
//                             ),
//                       ),
//                     ),
//                   ),
//                 );
//               }),
//             ),
//           ),
//         ),
//         body: SingleChildScrollView(
//           padding: const EdgeInsets.all(8.0),
//           child: Column(
//             children: [
//               Padding(
//                 padding: EdgeInsets.only(
//                     left: MediaQuery.sizeOf(context).width * 0.07),
//                 child: Row(
//                   mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//                   children: List.generate(AppAssets().mood.length, (index) {
//                     String mood = AppAssets().mood[index]['mood'];
//                     String image = AppAssets().mood[index]['image'];
//                     return Column(
//                       children: [
//                         SvgPicture.asset(image, width: 50, height: 50),
//                         const SizedBox(height: 10),
//                         Text(mood.tr,
//                             style: const TextStyle(
//                                 fontWeight: FontWeight.w700, fontSize: 10))
//                       ],
//                     );
//                   }),
//                 ),
//               ),
//               const SizedBox(height: 30),
//               cntrlr.isLoadingMood
//                   ? const Center(child: CircularProgressIndicator())
//                   : cntrlr.moodErrorMsg != null
//                       ? Center(child: Text(cntrlr.moodErrorMsg!))
//                       : cntrlr.mood.isEmpty
//                           ? Center(
//                               child: Text(
//                                 'No mood data available'.tr,
//                                 style: Theme.of(context).textTheme.titleMedium,
//                               ),
//                             )
//                           : _buildSyncfusionMoodChart(context, cntrlr),
//               SizedBox(
//                 height: MediaQuery.sizeOf(context).height * 0.2,
//                 child: Center(
//                   child: AutoSizeText(
//                     "Visible psychological pulsation".tr,
//                     maxLines: 1,
//                     style: Theme.of(context).textTheme.headlineLarge,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       );
//     });
//   }

//   Widget _buildSyncfusionMoodChart(BuildContext context, MoodController controller) {
//     return Container(
//       height: 300,
//       padding: const EdgeInsets.all(16),
//       child: Column(
//         children: [
//           Text(
//             'Mood Distribution',
//             style: Theme.of(context).textTheme.titleLarge,
//           ),
//           const SizedBox(height: 20),
//           Expanded(
//             child: SfCartesianChart(
//               primaryXAxis: CategoryAxis(
//                 labelStyle: const TextStyle(
//                   fontSize: 10,
//                   fontWeight: FontWeight.bold,
//                 ),
//                 labelRotation: 0,
//                 majorGridLines: const MajorGridLines(width: 0),
//               ),
//               primaryYAxis: NumericAxis(
//                 minimum: 0,
//                 maximum: 100,
//                 interval: 20,
//                 labelFormat: '{value}%',
//                 labelStyle: const TextStyle(
//                   fontSize: 10,
//                   fontWeight: FontWeight.bold,
//                 ),
//                 axisLine: const AxisLine(width: 0),
//                 majorTickLines: const MajorTickLines(size: 0),
//               ),
//               tooltipBehavior: TooltipBehavior(
//                 enable: true,
//                 format: 'point.x : point.y%',
//                 color: Colors.blueGrey,
//               ),
//               series: <ChartSeries>[
//                 ColumnSeries<dynamic, String>(
//                   dataSource: controller.mood,
//                   xValueMapper: (dynamic data, _) => data.mood ?? '',
//                   yValueMapper: (dynamic data, _) => data.percentage ?? 0,
//                   name: 'Mood',
//                   color: AppColors.primary,
//                   width: 0.7,
//                   borderRadius: const BorderRadius.vertical(
//                     top: Radius.circular(4),
//                   ),
//                   Add data labels to show percentages on top of bars
//                   dataLabelSettings: const DataLabelSettings(
//                     isVisible: true,
//                     labelAlignment: ChartDataLabelAlignment.top,
//                     textStyle: TextStyle(
//                       fontWeight: FontWeight.bold,
//                       fontSize: 10,
//                     ),
//                     formatter: (data, point, series, pointIndex, seriesIndex) => 
//                       '${data.percentage ?? 0}%',
//                   ),
//                 ),
//               ],
//               plotAreaBorderWidth: 0,
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }