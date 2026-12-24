package mikolka.vscode.providers.ui;

import mikolka.config.MetadataParser;
import vscode.ThemeColor;
import mikolka.config.VsCodeConfig;
import vscode.ExtensionContext;
import mikolka.vscode.definitions.DisposableProvider;
import vscode.StatusBarItem;

class FunkinUIProvider extends DisposableProvider {
    public static var instance:FunkinUIProvider = null;
	var item:StatusBarItem;
	var fcpkg:ExternalStorageTools;
    public function new(context:ExtensionContext) {
        if(instance != null){
            instance.dispose();
        }
        instance = this;
        fcpkg = context.getGlobalStore();
        item = Vscode.window.createStatusBarItem("funkin-fcpkg",Left,0);
        item.command = "mikolka.showqmenu";
        super(context);
        updateLabel();
    }
    public function updateLabel() {
        if(VsCodeConfig.instance.HAXELIB_PATH == ""){
            if(fcpkg.getInstalledHaxelibs().length == 0){
                item.text = "$(repo) Setup Funkin Compiler";
                item.backgroundColor = new ThemeColor('statusBarItem.errorBackground');
                item.tooltip = "Install FCPKG to use for code autocompletion";
                item.command = "mikolka.setup";
            }
            else{
                item.text = "$(repo) No FCPKG Selected";
                item.backgroundColor = new ThemeColor('statusBarItem.warningBackground');
                item.tooltip = "Select FCPKG to use for code autocompletion";
                item.command = "mikolka.setHaxelib";
            }
        }
        else{
            var lib = MetadataParser.readActiveMetadata();
            item.text = '$(repo) ${lib.name}';
            item.backgroundColor = null;
            item.tooltip = "Neat shortcut to most of the Funkin Compiler's features";
            item.command = "mikolka.showqmenu";
        }
        item.show();
    }
    override function dispose() {
        super.dispose();
        item.dispose();
    }
}