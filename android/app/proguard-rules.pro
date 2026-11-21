# Keep structured-output classes used by Firebase AI Logic generateObject().
-keepattributes *Annotation*, InnerClasses, Signature
-keep class com.airgap.airgap.Verdict { *; }
-keep class com.airgap.airgap.Verdict$Companion { *; }
-keep class com.airgap.airgap.Verdict$$serializer { *; }

# Bridge entry points are called by Flutter through reflection.
-keep class com.airgap.airgap.MainActivity { *; }
-keep class com.airgap.airgap.HybridAiHandler { *; }
