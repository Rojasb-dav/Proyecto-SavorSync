import org.junit.platform.engine.discovery.DiscoverySelectors;
import org.junit.platform.launcher.core.LauncherDiscoveryRequestBuilder;
import org.junit.platform.launcher.core.LauncherFactory;
import org.junit.platform.launcher.listeners.SummaryGeneratingListener;

public class ReferenceLauncher {
    public static void main(String[] args) {
        var selection = LauncherDiscoveryRequestBuilder.request()
                .selectors(DiscoverySelectors.selectPackage("co.edu.umb.foodies.backend"))
                .build();
        var results = new SummaryGeneratingListener();
        LauncherFactory.create().execute(selection, results);
        var summary = results.getSummary();
        System.out.printf("JUNIT found=%d passed=%d failed=%d skipped=%d aborted=%d containersFailed=%d%n",
                summary.getTestsFoundCount(), summary.getTestsSucceededCount(), summary.getTestsFailedCount(),
                summary.getTestsSkippedCount(), summary.getTestsAbortedCount(), summary.getContainersFailedCount());
        for (var failure : summary.getFailures()) {
            System.out.printf("JUNIT_FAILURE name=%s type=%s%n", failure.getTestIdentifier().getDisplayName(),
                    failure.getException().getClass().getSimpleName());
            for (var frame : failure.getException().getStackTrace()) {
                if (frame.getClassName().startsWith("co.edu.umb.foodies.backend")) {
                    System.out.println("JUNIT_FRAME " + frame);
                    break;
                }
            }
        }
        System.exit(summary.getTestsFoundCount() == 0 || summary.getTotalFailureCount() != 0 ? 1 : 0);
    }
}
