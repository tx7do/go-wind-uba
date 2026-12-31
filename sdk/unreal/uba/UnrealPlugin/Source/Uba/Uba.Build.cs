// Uba.Build.cs —— UE 5.x 插件模块构建：编译核心层（../../../core/uba_core.cpp）并桥接 FHttpModule。
using System.IO;
using UnrealBuildTool;

public class Uba : ModuleRules
{
	public Uba(ReadOnlyTargetRules Target) : base(Target)
	{
		PCHUsage = PCHUsageMode.UseExplicitOrSharedPCHs;
		// uba_core.cpp 使用标准 C++ 异常进行配置校验（std::invalid_argument）
		bEnableExceptions = true;

		PublicDependencyModuleNames.AddRange(new string[]
		{
			"Core"
		});

		PrivateDependencyModuleNames.AddRange(new string[]
		{
			"CoreUObject",
			"Engine",
			"HTTP",
			"Json"
		});

		// 纯 C++ 核心层源码（无 UE 依赖）：通过 Private/UbaCoreUnity.cpp 引入编译
		var CoreDir = Path.GetFullPath(Path.Combine(ModuleDirectory, "..", "..", "..", "core"));
		PublicIncludePaths.Add(CoreDir);
		PrivateIncludePaths.Add(CoreDir);
	}
}
