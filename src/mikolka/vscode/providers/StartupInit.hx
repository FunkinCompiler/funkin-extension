package mikolka.vscode.providers;

import mikolka.vscode.definitions.DisposableProvider;
import mikolka.config.VsCodeConfig;
using StringTools;

/**
 * This class manages the startup of the Funkin compiler
 */
class StartupInit extends DisposableProvider {
    var ctx:vscode.ExtensionContext;
    public function new(context:vscode.ExtensionContext) {
        super(context);
        ctx = context;
    }
    public function runStartupChecks() {
        var cfg = VsCodeConfig.instance;

        Vscode.window.showInformationMessage(Language.STARTUP_RUNNING_INFO);
        //
    }
}