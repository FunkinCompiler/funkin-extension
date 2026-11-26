package mikolka.helpers;

import mikolka.config.VsCodeConfig;
import js.Node;
import sys.FileSystem;
import haxe.DynamicAccess;
import haxe.io.Path;
import mikolka.install.backend.HaxeDownload;

class HaxeHelper {
	static var store:ExternalStorageTools;

	public static function getHaxelibExecutable():String {
		var haxelib_file = Sys.systemName() == "Windows" ? "haxelib.exe" : "haxelib";
		return Path.join([store.getCustomHaxeRootPath(), haxelib_file]);
	}

	public static function getHaxeExecutable():String {
		var haxe_file = Sys.systemName() == "Windows" ? "haxe.exe" : "haxe";
		return Path.join([store.getCustomHaxeRootPath(), haxe_file]);
	}

	public static function getHaxeStd():String {
		return Path.join([store.getCustomHaxeRootPath(), "std"]);
	}

	public static function applyHaxelibPath(overrideOnly:Bool = false) {
		// This changes haxelib path for the entire VSCode
		if (!overrideOnly || !Node.process.env["HAXELIB_PATH"].isNull())
			Node.process.env["HAXELIB_PATH"] = VsCodeConfig.instance.HAXELIB_PATH;
	}
	public inline static function resetHaxelibPath() {
		// This changes haxelib path for the entire VSCode
		Node.process.env["HAXELIB_PATH"] = "";
	}

	public static function getHaxeEnvVars():DynamicAccess<String> {
		final env = Node.process.env.copy();
		// if we have a custom haxelib executable, we need to make sure it's in the PATH of Haxe
		// - otherwise `haxelib run hxcpp/hxjava/hxcs` that Haxe runs on those targets will fail
		var haxelib = getHaxelibExecutable();
		if (FileSystem.exists(haxelib) && !FileSystem.isDirectory(haxelib)) {
			final separator = if (Sys.systemName() == "Windows") ";" else ":";
			env["PATH"] = Path.directory(haxelib) + separator + Sys.getEnv("PATH");
		}
		env["HAXE_STD_PATH"] = getHaxeStd();
		return env;
	}

	public static function activate(context:vscode.ExtensionContext, onComplete:Void->Void) {
		var ext = Vscode.extensions.getExtension("nadako.vshaxe");
		if(store.isNull()){
			store = context.getGlobalStore();
		}
		if (!ext.isActive) {
			ext.activate().then((x) -> {
				onComplete();
			});
		} else
			onComplete();
	}

	static var installationStarted:Bool = false;

	public static function checkVshaxeHaxelib(onValid:Void->Void, onError:String->Void) {
		if (store.isNull()){
			onError("VsHaxe did not initialise yet! This shouldn't happen, but retrying should work.");
			return;
		}
		var current_version = store.getHaxeVersion();
		if (current_version != Main.HAXE_VERSION && current_version != null) {
			store.clearCustomHaxe();
			current_version = null;
		}

		if (current_version == null) {
			if (installationStarted) {
				onError(Language.HAXE_INSTALL_PENDING);
				return;
			}
			installationStarted = true;
			HaxeDownload.installHaxe(store, () -> {
				installationStarted = false;
				onValid();
			}, s -> {
				installationStarted = false;
				onError(s);
			});
			return;
		}
		installationStarted = false;
		onValid();
	}
}
