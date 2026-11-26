package mikolka.vscode.definitions.tasks;

import vscode.TaskDefinition;

typedef FcpkgTaskDefinition = TaskDefinition & {
	targetDirectory:String,
	downloadOnly:Bool,
	downloadStageDirectory:Null<String>
}