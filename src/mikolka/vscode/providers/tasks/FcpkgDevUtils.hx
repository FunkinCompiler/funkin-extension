package mikolka.vscode.providers.tasks;

import js.Lib;
import js.Node;
import sys.io.File;
import mikolka.install.chips.MiscEnvChecks;
import haxe.DynamicAccess;
import mikolka.install.backend.TaskChips;
import haxe.Exception;
import vscode.OutputChannel;
import mikolka.install.FcpkgInstaller;
import haxe.io.Path;
import sys.FileSystem;
import mikolka.vscode.definitions.tasks.FcpkgTaskDefinition;
import js.lib.Promise;
import vscode.CustomExecution;
import vscode.ProviderResult;
import vscode.CancellationToken;
import vscode.TaskScope;
import vscode.Task;
import mikolka.vscode.definitions.DisposableProvider;

using StringTools;

// This are internal tasks to make fcpkg development a bit easier
class FcpkgDevUtils extends DisposableProvider {
	// This configures the code for the task
	var commandOutput:OutputChannel;
	var tools:ExternalStorageTools;
	var fcpkg:FcpkgInstaller;

	public function new(context:vscode.ExtensionContext) {
		tools = context.getGlobalStore();
		commandOutput = Vscode.window.createOutputChannel("FCPKG dev output");
		fcpkg = new FcpkgInstaller(tools, txt -> {
			trace(txt);
			commandOutput.appendLine(txt);
		});

        trace("Registered debug tools!");
		// Register task provider
		var disposeHook = Vscode.tasks.registerTaskProvider("funk-fcpkg", {
			resolveTask: resolveTask,
			provideTasks: token -> {
				var s1:FcpkgTaskDefinition = {
					type: "funk-fcpkg",
					downloadOnly: true,
					targetDirectory: ".stage_one",
					downloadStageDirectory: null
				};
				var s2:FcpkgTaskDefinition = {
					type: "funk-fcpkg",
					downloadOnly: false,
					targetDirectory: ".dev",
					downloadStageDirectory: ".stage_one"
				};
				var stage_one = new Task(s1, TaskScope.Workspace, "Execute Stage 1 (Download upstream sources)", "Funkin Compiler", getTask());
				var stage_two = new Task(s2, TaskScope.Workspace, "Execute stage 2 (Apply Fcpkg patches)", "Funkin Compiler", getTask());
				return [stage_one, stage_two];
			}
		});
		super(context, disposeHook);
	}

	function resolveTask(task:Task, token:CancellationToken):ProviderResult<Task> {
		trace("Resolving partial task");
		if (task.execution.isNull()) {
			var completeTask = new Task(task.definition, TaskScope.Workspace, "Compile Funkin CPPIA script", "Funk Cppia", getTask(), null);
			return completeTask;
		}
		return task;
	}

	function getTask():CustomExecution {
		return new CustomExecution(resolvedDefinition -> new Promise((accept, reject) -> {
			var manifest:FcpkgTaskDefinition = cast resolvedDefinition;
			if (Vscode.workspace.workspaceFolders == null || Vscode.workspace.workspaceFolders.length == 0) {
				reject("No folder seems to be opened! This is not supported!");
			} else {
				var full_project_path = Vscode.workspace.workspaceFolders[0].uri.fsPath;
				

				var full_dev_install_folder = Path.join([full_project_path, manifest.targetDirectory]);

				var full_manifest_path = Path.join([full_project_path, "install.json"]);
				if (!FileSystem.exists(full_manifest_path)) {
					reject("Install.json could not be found. Are you sure this is fcpkg source?");
				}

                // Clean up stage dir
                if(FileSystem.exists(full_dev_install_folder))
					FileManager.deleteDirRecursively(full_dev_install_folder);
                FileSystem.createDirectory(full_dev_install_folder);

                // copy deps already downloaded (if any)
                if (!manifest.downloadStageDirectory.isNull())
					FileManager.copyRec(Path.join([full_project_path, manifest.downloadStageDirectory]),full_dev_install_folder);
                
                // copy worlspace to stage dir
                FileManager.scanDirectory(full_project_path, s -> {
                    if(s.startsWith("/.")) return;
                    FileSystem.createDirectory(Path.join([full_dev_install_folder, Path.directory(s)]));
                    File.copy('$full_project_path/$s', Path.join([full_dev_install_folder, s]));
                }, s -> {});

				Node.process.env["HAXELIB_PATH"] = full_dev_install_folder;
				@:privateAccess
				var taskResult = TaskChips.runChips([
					MiscEnvChecks.waitForVsHaxe,
					fcpkg.installShallowFcpkgFolder(full_dev_install_folder, parser -> {
						if (!manifest.downloadStageDirectory.isNull())
							parser.manifest.installStage = 4;
						if (manifest.downloadOnly) {
							parser.manifest.funkinPatchRules = new DynamicAccess<String>();
							parser.manifest.fullReplaceableFiles = null;
						}
					})
				]);
                commandOutput.show();
				taskResult.then((_:Dynamic) -> {
					Node.process.env["HAXELIB_PATH"] = "";
					Interaction.displayInformation(Language.FUNKIN_SETUP_COMPLETED_SUCCESSFULLY).then(_ -> {
						commandOutput.hide();
					});
				}, (reason:String) -> {
					commandOutput.show();
					Node.process.env["HAXELIB_PATH"] = "";
					Interaction.displayError(reason).then(_ -> {
						commandOutput.hide();
						commandOutput.clear();
					});
				});
			}
		}));
	}

	override function dispose() {
		super.dispose();
		commandOutput.dispose();
	}
}
