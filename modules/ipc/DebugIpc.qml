import Quickshell.Io
import qs.services

IpcHandler {
    target: "debug"

    function hitboxes(how: string): string {
        return DebugViews.turn("hitboxes", how);
    }

    function redraws(how: string): string {
        return DebugViews.turn("redraws", how);
    }

    function status(): string {
        return DebugViews.status();
    }
}
