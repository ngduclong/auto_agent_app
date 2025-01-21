# Giữ lại các lớp liên quan đến device_apps (nếu cần)
#-keep class fr.g123k.deviceapps.** { *; }
#-keepclassmembers class fr.g123k.deviceapps.** { *; }

# Giữ lại các phương thức gọi qua MethodChannel
#-keep class io.flutter.plugin.common.MethodChannel { *; }
#-keepclassmembers class ** {
#    @android.webkit.JavascriptInterface <methods>;
#}

#-keep class com.transistorsoft.flutterbackgroundgeolocation.** { *; }
#-keep class io.flutter.embedding.** { *; }

# Giữ lại tất cả các lớp sử dụng Flutter
#-keep class io.flutter.** { *; }