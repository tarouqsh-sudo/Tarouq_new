# Stripe SDK ProGuard rules
-keep class com.stripe.android.** { *; }
-dontwarn com.stripe.android.**
-keep class com.stripe.android.pushProvisioning.** { *; }
-keepclassmembers class * {
    @com.stripe.android.annotations.* *;
}