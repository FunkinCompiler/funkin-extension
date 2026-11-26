package mikolka.install;

import vscode.Uri;
import haxe.Exception;
import sys.io.File;
import mikolka.install.files.ManifestParser;
import mikolka.install.chips.MiscEnvChecks;
import mikolka.install.backend.TaskChips;
import haxe.io.Path;
import sys.FileSystem;
import mikolka.config.VsCodeConfig;

class FcpkgInstaller {
    private var writeLine:String -> Void;
    private var storage:ExternalStorageTools;
    public function new(storage:ExternalStorageTools,onOutput:String -> Void) {
        writeLine = onOutput;
        this.storage = storage;
    }
	// path is a .fcpkg zip path
	public function installFcpkg(ctx:TaskChips, path:String) {
		var haxelib_name = Path.withoutExtension(Path.withoutDirectory(path));
		var haxelib_path = Path.join([storage.getHaxelibRootPath(), haxelib_name]);
		FileSystem.createDirectory(haxelib_path);
		VsCodeConfig.instance.HAXELIB_PATH = haxelib_path;
		HaxeHelper.applyHaxelibPath();

		ctx.appendTask(new MiscEnvChecks(writeLine).testEnvironment);

		ctx.appendTask((_resolve, _deny, _ctx) -> {
			try {
				ZipTools.extractZip(File.read(path), haxelib_path);
				_ctx.appendTask(installShallowFcpkgFolder(haxelib_path,null));
				_resolve();
			} catch (x:Exception) {
				_deny("Unpacking fcpkg zip failed! " + x.message);
			}
		});
		ctx.appendTask(chip_done);
	}
	public function installShallowFcpkgFolder(haxelib_path:String,manifestCustomise:Null<ManifestParser -> Void>) {
		return (_resolve, _deny, _ctx) -> {

			var manifest = new ManifestParser(haxelib_path);
			if(!manifestCustomise.isNull()) manifestCustomise(manifest);
			//TODO Replace with proper version management once we implement more versions
			if(manifest.installJsonVersion <= Main.INSTALL_VERSION){
				var installTasks = manifest.buildTaskList(writeLine);
				if (VsCodeConfig.instance.DEBUG) {
					writeLine('[DEBUG] Built ${installTasks.length} install tasks.');
					writeLine('[DEBUG] Starting from stage ${manifest.installStage}');
				}
				_ctx.appendManyTasks(installTasks);
				_resolve();
			}
			else {
				_deny("Incompatible fcpkg format. Please update the extension!");
			}
		}
	}
	
	public function downloadFcpkg(remote_source:Uri, onComplete:(fcpkgPath:String) -> Void) {
		var name = Path.withoutExtension(Path.withoutDirectory(remote_source.path));
		var download_path = storage.getTempPath();

		Process.runCurl(remote_source.toString(),'${name}.fcpkg', download_path, writeLine,
			onComplete.bind(Path.join([download_path, '${name}.fcpkg'])));
	}
	private function extractFcpkg() {
		
	}

    function chip_done(resolve:Void->Void, deny:String->Void, ctx:TaskChips) {
		storage.clearTempPath();
		writeLine("[SETUP] Setup done!");
		resolve();
	}
}