# android/app/proguard-rules.pro
# Flutter and the Google Mobile Ads SDK ship their own consumer rules, so very
# little is needed here. These keep the ad SDK's reflection-based parts intact.
-keep class com.google.android.gms.ads.** { *; }
-dontwarn com.google.android.gms.ads.**
