using UnrealBuildTool;
using System.Collections.Generic;

public class CardGameTarget : TargetRules
{
	public CardGameTarget(TargetInfo Target) : base(Target)
	{
		Type = TargetType.Game;
		DefaultBuildSettings = BuildSettingsVersion.Latest;
		IncludeOrderVersion = EngineIncludeOrderVersion.Latest;
		ExtraModuleNames.Add("CardGame");

		// Leave out what a card game in a browser never uses, to keep the download small.
		if (Target.Platform.ToString() == "Wasm")
		{
			ApplyTrimProfile("WebMinimal");
		}
	}
}
