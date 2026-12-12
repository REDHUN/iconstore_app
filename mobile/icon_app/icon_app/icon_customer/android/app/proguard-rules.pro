# Razorpay's checkout talks to its own Android SDK through a JavaScript bridge
# and reflected callbacks, so R8 must be told to leave those names alone.
# Without this a release build fails at the point of payment and nowhere else.
-keepattributes *Annotation*
-keepattributes JavascriptInterface
-keepclassmembers class * {
    @android.webkit.JavascriptInterface <methods>;
}
-keep class com.razorpay.** { *; }
-dontwarn com.razorpay.**
-optimizations !method/inlining/
-keepclasseswithmembers class * {
    public void onPayment*(...);
}
