package mikolka.vscode.providers.commands;

import vscode.Uri;
import mikolka.vscode.definitions.DisposableCommand;

class QuickMenuCommand extends DisposableCommand {
	public function new(context:vscode.ExtensionContext) {
		super(context);
		makeCommand("showqmenu", context, command_showMenu);
	}

	function command_showMenu() {
		var picker = ListPicker.makePickItem("Select action",[
            {
                label: "Install new FCPKG (completions for Funkin)",
                id: "setup"
            },
			{
                label: "Select FCPKG to use",
                id: "setHaxelib"
            },
			{
				label: "Funkin Cookbook (FNF modding wiki)",
				id: "fnf-docs",
				onSelect: () -> {
					Vscode.env.openExternal(Uri.parse("https://thekade.net/funkin-cookbook/index.html"));
				}
			},
			{
				label: "Funkin Compiler README",
        	    id: "fc-docs",
				onSelect: () -> {
					Vscode.env.openExternal(Uri.parse("https://github.com/FunkinCompiler/funkin-extension/blob/main/README.md"));
				}
			},
			{
                label: "Open Installed FCPKG folder (for removal/management)",
                id: "showHaxelibs",
				onSelect: () ->{
					Vscode.commands.executeCommand("mikolka.haxelib.inspect");
				}
            },
        ],id -> {
			Vscode.commands.executeCommand('mikolka.${id}');
		});
		picker.show();
	}
}