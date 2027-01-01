# Flutter & Dart
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep file_picker, path_provider, share_plus, printing & flutter_contacts plugin classes
-keep class com.mr.flutter.plugin.filepicker.** { *; }
-keep class dev.fluttercommunity.plus.share.** { *; }
-keep class net.nfet.flutter.printing.** { *; }
-keep class co.quis.flutter_contacts.** { *; }

# Silence harmless warnings from optional annotations & unused Play Core deferred components
-dontwarn com.google.android.play.core.**
-dontwarn java.awt.**
-dontwarn javax.imageio.**
-dontwarn org.slf4j.**
-dontwarn com.google.errorprone.annotations.**
