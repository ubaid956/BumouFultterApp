import 'package:app/Constants/color.dart';
import 'package:app/Controller/help_controller.dart';
import 'package:app/Utils/loading_overlays.dart';
import 'package:app/View/Help/components/incoming_requests.dart';
import 'package:app/View/Help/components/ongoing_requests.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:ripple_wave/ripple_wave.dart';

class HelpView extends StatefulWidget {
  const HelpView({super.key});

  @override
  State<HelpView> createState() => _HelpViewState();
}

class _HelpViewState extends State<HelpView> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Help'.tr),
        centerTitle: false,
        actions: [
          GetBuilder<HelpController>(builder: (cntrlr) {
            if (cntrlr.isLoading) {
              return const Padding(
                padding: EdgeInsets.only(right: 10.0),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(),
                ),
              );
            } else if (cntrlr.errorMessage != null) {
              return TextButton.icon(
                onPressed: () async {
                  await kOverlayWithAsync(asyncFunction: () async {
                    await Get.find<HelpController>().getMyCurrentHelp();
                  });
                },
                icon: const Icon(Icons.refresh),
                label: Text('Retry'.tr),
              );
            }
            return TextButton.icon(
              onPressed: () async {
                if (cntrlr.currentHelp != null) {
                  await kOverlayWithAsync(asyncFunction: () async {
                    await Get.find<HelpController>()
                        .cancelHelp(cntrlr.currentHelp!.id);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Help request cancelled'.tr),
                        ),
                      );
                    }
                  });
                } else {
                  await kOverlayWithAsync(asyncFunction: () async {
                    await Get.find<HelpController>()
                        .askForHelp(context, message: "Need help here".tr);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Help request sent'.tr),
                        ),
                      );
                    }
                  });
                }
              },
              icon: Center(
                child: cntrlr.currentHelp != null
                    ? RippleWave(
                        color: AppColors.primaryLight,
                        repeat: true,
                        child: SvgPicture.asset('assets/svgs/bell.svg'),
                      )
                    : const Icon(
                        Icons.notification_important,
                      ),
              ),
              label: Text(
                cntrlr.currentHelp != null
                    ? "Cancel Request".tr
                    : "Request Help".tr,
              ),
            );
          }),
        ],
      ),
      body: DefaultTabController(
        length: 2,
        child: Column(
          children: [
            GetBuilder<HelpController>(
              init: HelpController(),
              builder: (cntrlr) {
                return TabBar(
                  tabs: [
                    Tab(
                      icon: Badge(
                        offset: const Offset(15, -5),
                        isLabelVisible: cntrlr.ongoingHelps.isNotEmpty,
                        label: Text(
                          cntrlr.ongoingHelps.length.toString(),
                        ),
                        child: Text('Ongoing help'.tr),
                      ),
                    ),
                    Tab(
                      icon: Badge(
                        offset: const Offset(15, -5),
                        isLabelVisible: cntrlr.incomingHelps.isNotEmpty,
                        label: Text(
                          cntrlr.incomingHelps.length.toString(),
                        ),
                        child: Text('Incoming requests'.tr),
                      ),
                    ),
                  ],
                );
              },
            ),
            const Expanded(
              child: TabBarView(
                children: [
                  OngoingRequestsView(),
                  IncomingRequestsView(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    // GetBuilder<HelpController>(
    //   builder: (cntrlr) {
    //     if (cntrlr.isLoading) {
    //       return const Center(child: LoadingWidget(height: 100));
    //     } else if (cntrlr.currentHelp != null) {
    //       return OnGoingHelpWidget();
    //     } else {
    //       return const RequestHelpWidget();
    //     }
    //   },
    // );
  }
}
