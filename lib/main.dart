// import 'dart:developer' as developer;
// import 'dart:io';

// import 'package:aliyun_push/aliyun_push.dart';
// import 'package:app/Constants/api.dart';
// import 'package:app/Services/badge_service.dart';
// import 'package:app/bg_service.dart';
// import 'package:firebase_core/firebase_core.dart';
// import 'package:firebase_crashlytics/firebase_crashlytics.dart';
// import 'package:flutter/foundation.dart';
// import 'package:flutter/material.dart';
// import 'package:get/get.dart';
// import 'package:intl/date_symbol_data_local.dart';
// import 'package:intl/intl.dart';
// import 'package:shared_preferences/shared_preferences.dart';

// import 'Constants/language.dart';
// import 'Constants/theme.dart';
// import 'Data/Local/hive_storage.dart';
// import 'Model/ip_data.dart';
// import 'View/Splash/splash.dart';
// import 'firebase_options.dart';

// // Global instance of flutterLocalNotificationsPlugin
// // final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
// //     FlutterLocalNotificationsPlugin();

// IPData? ipData;

// // Future<void> initializeFirebase() async {
// //   try {
// //     await Firebase.initializeApp(
// //       options: DefaultFirebaseOptions.currentPlatform,
// //     );
// //     if (kReleaseMode) {
// //       FlutterError.onError = (errorDetails) {
// //         FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
// //       };
// //       PlatformDispatcher.instance.onError = (error, stack) {
// //         FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
// //         return true;
// //       };
// //     }
// //   } catch (e) {
// //     debugPrint('Firebase initialization failed: $e');
// //   }
// // }

// Future<void> main() async {
//   try {
//     WidgetsFlutterBinding.ensureInitialized();

//     // Initialize Firebase first
//     // try {
//     //   await initializeFirebase();
//     // } catch (e) {
//     //   debugPrint('Firebase initialization error: $e');
//     // }

//     // Initialize local storage
//     try {
//       await LocalStorage.init();
//     } catch (e) {
//       debugPrint('LocalStorage initialization error: $e');
//     }

//     // Initialize date formatting
//     try {
//       await initializeDateFormatting("zh_CH", "");
//     } catch (e) {
//       debugPrint('Date formatting initialization error: $e');
//     }

//     // Initialize notifications
//     try {
//       await NotificationsService().initialize();
//     } catch (e) {
//       debugPrint('Notifications initialization error: $e');
//     }

//     // Initialize BadgeService
//     try {
//       await Get.putAsync(() => BadgeService().init());
//       debugPrint('BadgeService initialized successfully');
//     } catch (e) {
//       debugPrint('BadgeService initialization error: $e');
//     }

//     // Initialize Aliyun Push with proper error handling
//     try {
//       await initAliyunPush();
//     } catch (e) {
//       debugPrint('Aliyun Push initialization error: $e');
//       // Critical: Don't let Aliyun errors crash the entire app
//     }

//     runApp(const MyApp());
//   } catch (e, stackTrace) {
//     debugPrint('Fatal error during initialization: $e');
//     debugPrint('Stack trace: $stackTrace');
//     // Still run the app even if initialization fails
//     runApp(const MyApp());
//   }
// }

// class MyApp extends StatelessWidget {
//   const MyApp({super.key});

//   @override
//   Widget build(BuildContext context) {
//     String languageCode = LocalStorage.getLanguageCode;
//     String countryCode = LocalStorage.getCountryCode;
//     return GestureDetector(
//       onTap: () {
//         FocusManager.instance.primaryFocus?.unfocus();
//       },
//       child: GetMaterialApp(
//         debugShowCheckedModeBanner: false,
//         translations: LocaleString(),
//         locale: Locale(languageCode, countryCode),
//         fallbackLocale: const Locale('en', 'US'),
//         title: "咘呣 Bumou",
//         theme: AppTheme.lightTheme(context),
//         home: const SplashView(),
//       ),
//     );
//   }
// }

// Future<void> initAliyunPush() async {
//   SharedPreferences prefs = await SharedPreferences.getInstance();
//   await prefs.setBool('aliyunPushInitialized', false);

//   try {
//     final AliyunPush aliyunPush = AliyunPush();
//     developer.log('Starting Aliyun Push initialization');

//     // Initialize FIRST, then get token
//     String appKey = Apis.aliyueApiKey;
//     String appSecret = Apis.aliyueAppSecret;

//     var result = await aliyunPush.initPush(
//       appKey: appKey,
//       appSecret: appSecret,
//     );
//     var code = result['code'];

//     if (code == kAliyunPushSuccessCode) {
//       developer.log('Aliyun Push initialized successfully');

//       // Create Android channel after successful initialization
//       if (Platform.isAndroid) {
//         try {
//           await aliyunPush.createAndroidChannel(
//             '8.0up',
//             'TestChannel',
//             3,
//             'Test notification channel',
//           );
//           developer.log('Android channel created');
//         } catch (e) {
//           developer.log('Error creating Android channel: $e');
//           // Continue even if channel creation fails
//         }
//       }

//       // THEN fetch the device token after successful initialization
//       try {
//         String token = await aliyunPush.getDeviceId();
//         developer.log('Device token: $token');
//       } catch (e) {
//         developer.log('Error getting device token: $e');
//       }

//       // Set message receiver
//       try {
//         aliyunPush.addMessageReceiver(
//           onNotification: onNotification,
//           onMessage: onMessage,
//           onNotificationOpened: onNotificationOpened,
//           onNotificationRemoved: onNotificationRemoved,
//           onIOSChannelOpened: onIOSChannelOpened,
//           onIOSRegisterDeviceTokenSuccess: onIOSRegisterDeviceTokenSuccess,
//           onIOSRegisterDeviceTokenFailed: onIOSRegisterDeviceTokenFailed,
//         );
//         developer.log('Message receiver added');
//       } catch (e) {
//         developer.log('Error adding message receiver: $e');
//       }

//       await prefs.setBool('aliyunPushInitialized', true);
//     } else {
//       String errorMsg = result['errorMsg'] ?? 'Unknown error';
//       developer.log('Aliyun Push initialization failed: $errorMsg');
//     }
//   } catch (e) {
//     developer.log('Aliyun Push initialization error: $e');
//     // Re-throw more specific exceptions but catch general ones
//     if (e is ArgumentError || e is TypeError) {
//       throw e; // Re-throw critical errors
//     }
//     // For other errors, just log and continue
//   }
// }

// // Aliyun Push Callbacks
// Future<void> onNotification(Map<dynamic, dynamic> message) async {
//   final Map<String, dynamic> stringMessage = Map<String, dynamic>.from(message);
//   try {
//     developer.log("Notification received: $stringMessage");
//     await NotificationsService().show(stringMessage); // Add this
//   } catch (e) {
//     developer.log("Error in onNotification: $e");
//   }
// }

// Future<void> onMessage(Map<dynamic, dynamic> message) async {
//   final Map<String, dynamic> stringMessage = Map<String, dynamic>.from(message);

//   try {
//     developer.log("Message Received: $message");
//     await NotificationsService().show(stringMessage);
//   } catch (e) {
//     developer.log("Error in onMessage: $e");
//   }
// }

// Future<void> onNotificationOpened(Map<dynamic, dynamic> message) async {
//   try {
//     developer.log("Notification Opened: $message");
//   } catch (e) {
//     developer.log("Error in onNotificationOpened: $e");
//   }
// }

// Future<void> onNotificationRemoved(Map<dynamic, dynamic> message) async {
//   try {
//     developer.log("Notification Removed: $message");
//   } catch (e) {
//     developer.log("Error in onNotificationRemoved: $e");
//   }
// }

// Future<void> onIOSChannelOpened(Map<dynamic, dynamic> message) async {
//   try {
//     developer.log("iOS Channel Opened: $message");
//   } catch (e) {
//     developer.log("Error in onIOSChannelOpened: $e");
//   }
// }

// Future<void> onIOSRegisterDeviceTokenSuccess(
//   Map<dynamic, dynamic> message,
// ) async {
//   try {
//     developer.log("iOS Device Token Registration Success: $message");
//   } catch (e) {
//     developer.log("Error in onIOSRegisterDeviceTokenSuccess: $e");
//   }
// }

// Future<void> onIOSRegisterDeviceTokenFailed(
//   Map<dynamic, dynamic> message,
// ) async {
//   try {
//     developer.log("iOS Device Token Registration Failed: $message");
//   } catch (e) {
//     developer.log("Error in onIOSRegisterDeviceTokenFailed: $e");
//   }
// }

import 'dart:developer' as developer;
import 'dart:io';

import 'package:aliyun_push/aliyun_push.dart';
import 'package:app/Constants/api.dart';
import 'package:app/Services/badge_service.dart';
import 'package:app/bg_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'Constants/language.dart';
import 'Constants/theme.dart';
import 'Data/Local/hive_storage.dart';
import 'Model/ip_data.dart';
import 'View/Splash/splash.dart';
import 'firebase_options.dart';

// Global instance of flutterLocalNotificationsPlugin
// final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
//     FlutterLocalNotificationsPlugin();

IPData? ipData;

Future<void> initializeFirebase() async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    if (kReleaseMode) {
      FlutterError.onError = (errorDetails) {
        FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
      };
      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };
    }
  } catch (e) {
    debugPrint('Firebase initialization failed: $e');
  }
}

Future<void> main() async {
  try {
    WidgetsFlutterBinding.ensureInitialized();

    // Initialize Firebase first
    try {
      await initializeFirebase();
    } catch (e) {
      debugPrint('Firebase initialization error: $e');
    }

    // Initialize local storage
    try {
      await LocalStorage.init();
    } catch (e) {
      debugPrint('LocalStorage initialization error: $e');
    }

    // Initialize date formatting
    try {
      await initializeDateFormatting("zh_CH", "");
    } catch (e) {
      debugPrint('Date formatting initialization error: $e');
    }

    // Initialize notifications
    try {
      await NotificationsService().initialize();
    } catch (e) {
      debugPrint('Notifications initialization error: $e');
    }

    // Initialize BadgeService
    try {
      await Get.putAsync(() => BadgeService().init());
      debugPrint('BadgeService initialized successfully');
    } catch (e) {
      debugPrint('BadgeService initialization error: $e');
    }

    // Initialize Aliyun Push with proper error handling
    try {
      await initAliyunPush();
    } catch (e) {
      debugPrint('Aliyun Push initialization error: $e');
      // Critical: Don't let Aliyun errors crash the entire app
    }

    runApp(const MyApp());
  } catch (e, stackTrace) {
    debugPrint('Fatal error during initialization: $e');
    debugPrint('Stack trace: $stackTrace');
    // Still run the app even if initialization fails
    runApp(const MyApp());
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    String languageCode = LocalStorage.getLanguageCode;
    String countryCode = LocalStorage.getCountryCode;
    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: GetMaterialApp(
        debugShowCheckedModeBanner: false,
        translations: LocaleString(),
        locale: Locale(languageCode, countryCode),
        fallbackLocale: const Locale('en', 'US'),
        title: "咘呣 Bumou",
        theme: AppTheme.lightTheme(context),
        home: const SplashView(),
      ),
    );
  }
}

Future<void> initAliyunPush() async {
  SharedPreferences prefs = await SharedPreferences.getInstance();
  await prefs.setBool('aliyunPushInitialized', false);

  try {
    final AliyunPush aliyunPush = AliyunPush();
    developer.log('Starting Aliyun Push initialization');

    // Initialize FIRST, then get token
    String appKey = Apis.aliyueApiKey;
    String appSecret = Apis.aliyueAppSecret;

    var result =
        await aliyunPush.initPush(appKey: appKey, appSecret: appSecret);
    var code = result['code'];

    if (code == kAliyunPushSuccessCode) {
      developer.log('Aliyun Push initialized successfully');

      // Create Android channel after successful initialization
      if (Platform.isAndroid) {
        try {
          await aliyunPush.createAndroidChannel(
            '8.0up',
            'TestChannel',
            3,
            'Test notification channel',
          );
          developer.log('Android channel created');
        } catch (e) {
          developer.log('Error creating Android channel: $e');
          // Continue even if channel creation fails
        }
      }

      // THEN fetch the device token after successful initialization
      try {
        String token = await aliyunPush.getDeviceId();
        developer.log('Device token: $token');
      } catch (e) {
        developer.log('Error getting device token: $e');
      }

      // Set message receiver
      try {
        aliyunPush.addMessageReceiver(
          onNotification: onNotification,
          onMessage: onMessage,
          onNotificationOpened: onNotificationOpened,
          onNotificationRemoved: onNotificationRemoved,
          onIOSChannelOpened: onIOSChannelOpened,
          onIOSRegisterDeviceTokenSuccess: onIOSRegisterDeviceTokenSuccess,
          onIOSRegisterDeviceTokenFailed: onIOSRegisterDeviceTokenFailed,
        );
        developer.log('Message receiver added');
      } catch (e) {
        developer.log('Error adding message receiver: $e');
      }

      await prefs.setBool('aliyunPushInitialized', true);
    } else {
      String errorMsg = result['errorMsg'] ?? 'Unknown error';
      developer.log('Aliyun Push initialization failed: $errorMsg');
    }
  } catch (e) {
    developer.log('Aliyun Push initialization error: $e');
    // Re-throw more specific exceptions but catch general ones
    if (e is ArgumentError || e is TypeError) {
      throw e; // Re-throw critical errors
    }
    // For other errors, just log and continue
  }
}

// Aliyun Push Callbacks
Future<void> onNotification(Map<dynamic, dynamic> message) async {
  final Map<String, dynamic> stringMessage = Map<String, dynamic>.from(message);
  try {
    developer.log("Notification received: $stringMessage");
  } catch (e) {
    developer.log("Error in onNotification: $e");
  }
}

Future<void> onMessage(Map<dynamic, dynamic> message) async {
  try {
    developer.log("Message Received: $message");
  } catch (e) {
    developer.log("Error in onMessage: $e");
  }
}

Future<void> onNotificationOpened(Map<dynamic, dynamic> message) async {
  try {
    developer.log("Notification Opened: $message");
  } catch (e) {
    developer.log("Error in onNotificationOpened: $e");
  }
}

Future<void> onNotificationRemoved(Map<dynamic, dynamic> message) async {
  try {
    developer.log("Notification Removed: $message");
  } catch (e) {
    developer.log("Error in onNotificationRemoved: $e");
  }
}

Future<void> onIOSChannelOpened(Map<dynamic, dynamic> message) async {
  try {
    developer.log("iOS Channel Opened: $message");
  } catch (e) {
    developer.log("Error in onIOSChannelOpened: $e");
  }
}

Future<void> onIOSRegisterDeviceTokenSuccess(
    Map<dynamic, dynamic> message) async {
  try {
    developer.log("iOS Device Token Registration Success: $message");
  } catch (e) {
    developer.log("Error in onIOSRegisterDeviceTokenSuccess: $e");
  }
}

Future<void> onIOSRegisterDeviceTokenFailed(
    Map<dynamic, dynamic> message) async {
  try {
    developer.log("iOS Device Token Registration Failed: $message");
  } catch (e) {
    developer.log("Error in onIOSRegisterDeviceTokenFailed: $e");
  }
}
