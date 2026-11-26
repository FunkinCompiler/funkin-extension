package mikolka.utils;

class JsonUtils {
	/**
	* Merges two objects into one. Usefur for providing default values for parsed JSON objects.
	*
	* This is actually a P-Slice utility 
	**/
    public static function mergeWithJson(target:Dynamic,source:Dynamic,?ignoreFields:Array<String>):Dynamic{
		if(ignoreFields == null) ignoreFields = [];

		var fillInFields = Reflect.fields(target).filterInto(s -> !ignoreFields.contains(s));

		if(source == null) return target;
		Reflect.fields(source).forEach(field -> {
			if(fillInFields.contains(field)) Reflect.setField(target,field,Reflect.field(source,field));
			else if (!ignoreFields.contains(field)) trace('Class doesn\'t contain field field $field');
		});
		return target;
	}
}