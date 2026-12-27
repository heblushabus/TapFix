package local.tapfix;

import de.robv.android.xposed.IXposedHookLoadPackage;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;

/**
 * Pixel Launcher starts its "recents" animation as soon as a finger touches the bottom gesture
 * strip. A plain tap there can then push a newly opened screen into the background.
 * This turns on the launcher's own deferred mode: it waits until the finger moves.
 */
public class Hook implements IXposedHookLoadPackage {
    private static final String LAUNCHER = "com.google.android.apps.nexuslauncher";
    private static final String CONSUMER =
            "com.android.quickstep.inputconsumers.OtherActivityInputConsumer";
    /** Position of "boolean isDeferredDownTarget" in the constructor. */
    private static final int ARG = 4;

    @Override
    public void handleLoadPackage(XC_LoadPackage.LoadPackageParam lpp) {
        if (!LAUNCHER.equals(lpp.packageName)) return;
        try {
            Class<?> c = XposedHelpers.findClass(CONSUMER, lpp.classLoader);
            int n = 0;
            for (java.lang.reflect.Constructor<?> k : c.getDeclaredConstructors()) {
                Class<?>[] p = k.getParameterTypes();
                if (p.length <= ARG || p[ARG] != boolean.class) continue;
                XposedBridge.hookMethod(k, new XC_MethodHook() {
                    @Override
                    protected void beforeHookedMethod(MethodHookParam param) {
                        param.args[ARG] = Boolean.TRUE;
                    }
                });
                n++;
            }
            XposedBridge.log("TapFix: " + (n > 0 ? "active" : "constructor changed, doing nothing"));
        } catch (Throwable t) {
            XposedBridge.log("TapFix: launcher code changed, doing nothing: " + t);
        }
    }
}
