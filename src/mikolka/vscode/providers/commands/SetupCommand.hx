package mikolka.vscode.providers.commands;

import mikolka.vscode.providers.ui.FunkinUIProvider;
import mikolka.install.chips.MiscEnvChecks;
import mikolka.install.FcpkgInstaller;
import mikolka.install.backend.TaskChips;
import vscode.OutputChannel;
import sys.FileSystem;
import mikolka.vscode.definitions.DisposableCommand;

class SetupCommand extends DisposableCommand {
	var commandOutput:OutputChannel;
	var context:vscode.ExtensionContext;
	var fcpkg:FcpkgInstaller;

	public function new(context:vscode.ExtensionContext) {
		this.context = context;
		fcpkg = new FcpkgInstaller(context.getGlobalStore(), writeLine);
		commandOutput = Vscode.window.createOutputChannel("Funkin compiler");
		super(context, makeCommand("setup", context, HaxeHelper.activate.bind(context, command_setup)));
	}

	private function writeLine(txt:String) {
		trace(txt);
		commandOutput.appendLine(txt);
	}

	private function showConsoleOutput(initMsg:String) {
		commandOutput.show();
		writeLine(initMsg);
	}

	private function command_setup() {
		var taskResult = TaskChips.runChips([MiscEnvChecks.waitForVsHaxe, pickHaxelibRepo]);
		taskResult.then((_:Dynamic) -> {
			FunkinUIProvider.instance?.updateLabel();
			Vscode.commands.executeCommand("haxe.restartLanguageServer");
			Interaction.displayInformation(Language.FUNKIN_SETUP_COMPLETED_SUCCESSFULLY).then(_ -> {
				commandOutput.hide();
			});
		}, (reason:String) -> {
			commandOutput.show();
			Interaction.displayError(reason).then(_ -> {
				commandOutput.hide();
				commandOutput.clear();
			});
		});
	}


	function pickHaxelibRepo(resolve:Void->Void, deny:String->Void, ctx:TaskChips) {
		trace("Request setup");
		ListPicker.pickFcpkgUri("Select fcpkg package to install", target -> {
			if (target == null)
				deny("No haxelib folder was set");
			else if (target.scheme == "file") {
				var path = target.fsPath;
				showConsoleOutput('Installing fcpkg from ${path}');
				if (!FileSystem.exists(path)) {
					deny("This fcpkg does not exist!");
				} else {
					fcpkg.installFcpkg(ctx, path);
					resolve();
				}
			} else {
				showConsoleOutput('Downloading fcpkg from ${target.toString()}');
				fcpkg.downloadFcpkg(target, fcpkgPath -> {
					if (!FileSystem.exists(fcpkgPath)) {
						deny("Could not download the package!");
					} else {
						writeLine("Downloaded. Installing...");
						fcpkg.installFcpkg(ctx, fcpkgPath);
						resolve();
					}
				});
			}
		});
	}

	override function dispose() {
		super.dispose();
		commandOutput.dispose();
	}
}
