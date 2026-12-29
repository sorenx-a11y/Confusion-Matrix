#!/usr/bin/env python3
"""生成 ImgDecipher.xcodeproj（经典 pbxproj 格式，Xcode 14+ 可直接打开）。

用法：
    python tools/gen_xcodeproj.py
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PROJECT_DIR = ROOT / "ImgDecipher.xcodeproj"
PBXPROJ = PROJECT_DIR / "project.pbxproj"
SCHEME = PROJECT_DIR / "xcshareddata" / "xcschemes" / "ImgDecipher.xcscheme"

TARGET_NAME = "ImgDecipher"
BUNDLE_ID = "com.example.imgdecipher"

SWIFT_FILES = [
    "ImgDecipherApp.swift",
    "Models.swift",
    "PixelImage.swift",
    "ImageProcessor.swift",
    "ImagePipeline.swift",
    "ShareableImage.swift",
    "Components.swift",
    "ContentView.swift",
    "RootView.swift",
    "SettingsView.swift",
    "AboutView.swift",
    "GalleryStore.swift",
    "GalleryView.swift",
    "Localization.swift",
]
ASSET_ITEM = "Assets.xcassets"


def core_id(n: int) -> str:
    return "A1" + "0" * 20 + f"{n:02X}"


def ref_id(n: int) -> str:
    return "A1" + "0" * 18 + "01" + f"{n:02X}"


def build_id(n: int) -> str:
    return "A1" + "0" * 18 + "02" + f"{n:02X}"


# 核心对象
ID_MAIN_GROUP = core_id(0x01)
ID_PRODUCTS_GROUP = core_id(0x02)
ID_SOURCE_GROUP = core_id(0x03)
ID_APP_PRODUCT = core_id(0x04)
ID_TARGET = core_id(0x05)
ID_SOURCES_PHASE = core_id(0x06)
ID_FRAMEWORKS_PHASE = core_id(0x07)
ID_RESOURCES_PHASE = core_id(0x08)
ID_PROJECT_CONFIG_LIST = core_id(0x09)
ID_TARGET_CONFIG_LIST = core_id(0x0A)
ID_PROJECT_DEBUG = core_id(0x0B)
ID_PROJECT_RELEASE = core_id(0x0C)
ID_TARGET_DEBUG = core_id(0x0D)
ID_TARGET_RELEASE = core_id(0x0E)
ID_PROJECT = core_id(0xFF)

# 文件引用与构建文件
FILE_ITEMS = [(name, "sourcecode.swift") for name in SWIFT_FILES]
FILE_ITEMS.append((ASSET_ITEM, "folder.assetcatalog"))

FILE_REFS = [(ref_id(i), name, ftype) for i, (name, ftype) in enumerate(FILE_ITEMS)]
BUILD_FILES = [(build_id(i), ref_id(i), name, ftype) for i, (name, ftype) in enumerate(FILE_ITEMS)]


def build_files_section() -> str:
    lines = ["/* Begin PBXBuildFile section */"]
    for bid, rid, name, ftype in BUILD_FILES:
        phase = "Sources" if ftype == "sourcecode.swift" else "Resources"
        lines.append(
            f"\t\t{bid} /* {name} in {phase} */ = {{isa = PBXBuildFile; fileRef = {rid} /* {name} */; }};"
        )
    lines.append("/* End PBXBuildFile section */")
    return "\n".join(lines)


def file_reference_section() -> str:
    lines = ["/* Begin PBXFileReference section */"]
    lines.append(
        f"\t\t{ID_APP_PRODUCT} /* {TARGET_NAME}.app */ = {{isa = PBXFileReference; "
        f"explicitFileType = wrapper.application; includeInIndex = 0; path = {TARGET_NAME}.app; "
        f"sourceTree = BUILT_PRODUCTS_DIR; }};"
    )
    for rid, name, ftype in FILE_REFS:
        lines.append(
            f"\t\t{rid} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = {ftype}; "
            f"path = {name}; sourceTree = \"<group>\"; }};"
        )
    lines.append("/* End PBXFileReference section */")
    return "\n".join(lines)


def frameworks_phase_section() -> str:
    return f"""/* Begin PBXFrameworksBuildPhase section */
\t\t{ID_FRAMEWORKS_PHASE} /* Frameworks */ = {{
\t\t\tisa = PBXFrameworksBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
/* End PBXFrameworksBuildPhase section */"""


def groups_section() -> str:
    children = "\n".join(f"\t\t\t\t{rid} /* {name} */," for rid, name, _ in FILE_REFS)
    return f"""/* Begin PBXGroup section */
\t\t{ID_MAIN_GROUP} = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{ID_SOURCE_GROUP} /* {TARGET_NAME} */,
\t\t\t\t{ID_PRODUCTS_GROUP} /* Products */,
\t\t\t);
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{ID_PRODUCTS_GROUP} /* Products */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{ID_APP_PRODUCT} /* {TARGET_NAME}.app */,
\t\t\t);
\t\t\tname = Products;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{ID_SOURCE_GROUP} /* {TARGET_NAME} */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{children}
\t\t\t);
\t\t\tpath = {TARGET_NAME};
\t\t\tsourceTree = "<group>";
\t\t}};
/* End PBXGroup section */"""


def native_target_section() -> str:
    return f"""/* Begin PBXNativeTarget section */
\t\t{ID_TARGET} /* {TARGET_NAME} */ = {{
\t\t\tisa = PBXNativeTarget;
\t\t\tbuildConfigurationList = {ID_TARGET_CONFIG_LIST} /* Build configuration list for PBXNativeTarget "{TARGET_NAME}" */;
\t\t\tbuildPhases = (
\t\t\t\t{ID_SOURCES_PHASE} /* Sources */,
\t\t\t\t{ID_FRAMEWORKS_PHASE} /* Frameworks */,
\t\t\t\t{ID_RESOURCES_PHASE} /* Resources */,
\t\t\t);
\t\t\tbuildRules = (
\t\t\t);
\t\t\tdependencies = (
\t\t\t);
\t\t\tname = {TARGET_NAME};
\t\t\tproductName = {TARGET_NAME};
\t\t\tproductReference = {ID_APP_PRODUCT} /* {TARGET_NAME}.app */;
\t\t\tproductType = "com.apple.product-type.application";
\t\t}};
/* End PBXNativeTarget section */"""


def project_section() -> str:
    return f"""/* Begin PBXProject section */
\t\t{ID_PROJECT} /* Project object */ = {{
\t\t\tisa = PBXProject;
\t\t\tattributes = {{
\t\t\t\tBuildIndependentTargetsInParallel = 1;
\t\t\t\tLastSwiftUpdateCheck = 1500;
\t\t\t\tLastUpgradeCheck = 1500;
\t\t\t\tTargetAttributes = {{
\t\t\t\t\t{ID_TARGET} = {{
\t\t\t\t\t\tCreatedOnToolsVersion = 15.0;
\t\t\t\t\t}};
\t\t\t\t}};
\t\t\t}};
\t\t\tbuildConfigurationList = {ID_PROJECT_CONFIG_LIST} /* Build configuration list for PBXProject "{TARGET_NAME}" */;
\t\t\tcompatibilityVersion = "Xcode 14.0";
\t\t\tdevelopmentRegion = en;
\t\t\thasScannedForEncodings = 0;
\t\t\tknownRegions = (
\t\t\t\ten,
\t\t\t\tBase,
\t\t\t);
\t\t\tmainGroup = {ID_MAIN_GROUP};
\t\t\tproductRefGroup = {ID_PRODUCTS_GROUP} /* Products */;
\t\t\tprojectDirPath = "";
\t\t\tprojectRoot = "";
\t\t\ttargets = (
\t\t\t\t{ID_TARGET} /* {TARGET_NAME} */,
\t\t\t);
\t\t}};
/* End PBXProject section */"""


def resources_phase_section() -> str:
    asset_idx = len(SWIFT_FILES)
    bid = build_id(asset_idx)
    rid = ref_id(asset_idx)
    return f"""/* Begin PBXResourcesBuildPhase section */
\t\t{ID_RESOURCES_PHASE} /* Resources */ = {{
\t\t\tisa = PBXResourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t\t{bid} /* {ASSET_ITEM} in Resources */,
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
/* End PBXResourcesBuildPhase section */"""


def sources_phase_section() -> str:
    items = "\n".join(
        f"\t\t\t\t{build_id(i)} /* {name} in Sources */," for i, name in enumerate(SWIFT_FILES)
    )
    return f"""/* Begin PBXSourcesBuildPhase section */
\t\t{ID_SOURCES_PHASE} /* Sources */ = {{
\t\t\tisa = PBXSourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
{items}
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
/* End PBXSourcesBuildPhase section */"""


PROJECT_DEBUG_SETTINGS = """\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;
\t\t\t\tCLANG_ENABLE_MODULES = YES;
\t\t\t\tCLANG_ENABLE_OBJC_ARC = YES;
\t\t\t\tCLANG_ENABLE_OBJC_WEAK = YES;
\t\t\t\tCLANG_WARN_BOOL_CONVERSION = YES;
\t\t\t\tCLANG_WARN_CONSTANT_CONVERSION = YES;
\t\t\t\tCLANG_WARN_EMPTY_BODY = YES;
\t\t\t\tCLANG_WARN_ENUM_CONVERSION = YES;
\t\t\t\tCLANG_WARN_INT_CONVERSION = YES;
\t\t\t\tCLANG_WARN_UNREACHABLE_CODE = YES;
\t\t\t\tCOPY_PHASE_STRIP = NO;
\t\t\t\tDEBUG_INFORMATION_FORMAT = dwarf;
\t\t\t\tENABLE_STRICT_OBJC_MSGSEND = YES;
\t\t\t\tENABLE_TESTABILITY = YES;
\t\t\t\tGCC_C_LANGUAGE_STANDARD = gnu17;
\t\t\t\tGCC_NO_COMMON_BLOCKS = YES;
\t\t\t\tGCC_OPTIMIZATION_LEVEL = 0;
\t\t\t\tGCC_PREPROCESSOR_DEFINITIONS = (
\t\t\t\t\t"DEBUG=1",
\t\t\t\t\t"$(inherited)",
\t\t\t\t);
\t\t\t\tGCC_WARN_ABOUT_RETURN_TYPE = YES_ERROR;
\t\t\t\tGCC_WARN_UNINITIALIZED_AUTOS = YES_AGGRESSIVE;
\t\t\t\tGCC_WARN_UNUSED_FUNCTION = YES;
\t\t\t\tGCC_WARN_UNUSED_VARIABLE = YES;
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 26.0;
\t\t\t\tMTL_ENABLE_DEBUG_INFO = INCLUDE_SOURCE;
\t\t\t\tMTL_FAST_MATH = YES;
\t\t\t\tONLY_ACTIVE_ARCH = YES;
\t\t\t\tSDKROOT = iphoneos;
\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = "DEBUG $(inherited)";
\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = "-Onone";
\t\t\t\tSWIFT_VERSION = 5.0;"""

PROJECT_RELEASE_SETTINGS = """\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;
\t\t\t\tCLANG_ENABLE_MODULES = YES;
\t\t\t\tCLANG_ENABLE_OBJC_ARC = YES;
\t\t\t\tCLANG_ENABLE_OBJC_WEAK = YES;
\t\t\t\tCLANG_WARN_BOOL_CONVERSION = YES;
\t\t\t\tCLANG_WARN_CONSTANT_CONVERSION = YES;
\t\t\t\tCLANG_WARN_EMPTY_BODY = YES;
\t\t\t\tCLANG_WARN_ENUM_CONVERSION = YES;
\t\t\t\tCLANG_WARN_INT_CONVERSION = YES;
\t\t\t\tCLANG_WARN_UNREACHABLE_CODE = YES;
\t\t\t\tCOPY_PHASE_STRIP = NO;
\t\t\t\tDEBUG_INFORMATION_FORMAT = "dwarf-with-dsym";
\t\t\t\tENABLE_NS_ASSERTIONS = NO;
\t\t\t\tENABLE_STRICT_OBJC_MSGSEND = YES;
\t\t\t\tGCC_C_LANGUAGE_STANDARD = gnu17;
\t\t\t\tGCC_NO_COMMON_BLOCKS = YES;
\t\t\t\tGCC_WARN_ABOUT_RETURN_TYPE = YES_ERROR;
\t\t\t\tGCC_WARN_UNINITIALIZED_AUTOS = YES_AGGRESSIVE;
\t\t\t\tGCC_WARN_UNUSED_FUNCTION = YES;
\t\t\t\tGCC_WARN_UNUSED_VARIABLE = YES;
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 26.0;
\t\t\t\tMTL_ENABLE_DEBUG_INFO = NO;
\t\t\t\tMTL_FAST_MATH = YES;
\t\t\t\tSDKROOT = iphoneos;
\t\t\t\tSWIFT_COMPILATION_MODE = wholemodule;
\t\t\t\tSWIFT_VERSION = 5.0;
\t\t\t\tVALIDATE_PRODUCT = YES;"""

TARGET_SETTINGS = f"""\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
\t\t\t\tASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tCURRENT_PROJECT_VERSION = 1;
\t\t\t\tENABLE_PREVIEWS = YES;
\t\t\t\tGENERATE_INFOPLIST_FILE = YES;
\t\t\t\tINFOPLIST_KEY_CFBundleDisplayName = "混淆解密";
\t\t\t\tINFOPLIST_KEY_NSPhotoLibraryAddUsageDescription = "用于把解密后的图片保存到相册";
\t\t\t\tINFOPLIST_KEY_NSPhotoLibraryUsageDescription = "用于选择要解密的混淆图";
\t\t\t\tINFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES;
\t\t\t\tINFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents = YES;
\t\t\t\tINFOPLIST_KEY_UILaunchScreen_Generation = YES;
\t\t\t\tINFOPLIST_KEY_UISupportedInterfaceOrientations_iPad = "UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight";
\t\t\t\tINFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone = "UIInterfaceOrientationPortrait UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight";
\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (
\t\t\t\t\t"$(inherited)",
\t\t\t\t\t"@executable_path/Frameworks",
\t\t\t\t);
\t\t\t\tMARKETING_VERSION = 1.0;
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = {BUNDLE_ID};
\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;
\t\t\t\tSWIFT_VERSION = 5.0;
\t\t\t\tTARGETED_DEVICE_FAMILY = "1,2";"""


def build_configuration_section() -> str:
    def config(cid: str, name: str, settings: str) -> str:
        return f"""\t\t{cid} /* {name} */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
{settings}
\t\t\t}};
\t\t\tname = {name};
\t\t}};"""

    return "\n".join(
        [
            "/* Begin XCBuildConfiguration section */",
            config(ID_PROJECT_DEBUG, "Debug", PROJECT_DEBUG_SETTINGS),
            config(ID_PROJECT_RELEASE, "Release", PROJECT_RELEASE_SETTINGS),
            config(ID_TARGET_DEBUG, "Debug", TARGET_SETTINGS),
            config(ID_TARGET_RELEASE, "Release", TARGET_SETTINGS),
            "/* End XCBuildConfiguration section */",
        ]
    )


def configuration_list_section() -> str:
    return f"""/* Begin XCConfigurationList section */
\t\t{ID_PROJECT_CONFIG_LIST} /* Build configuration list for PBXProject "{TARGET_NAME}" */ = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{ID_PROJECT_DEBUG} /* Debug */,
\t\t\t\t{ID_PROJECT_RELEASE} /* Release */,
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};
\t\t{ID_TARGET_CONFIG_LIST} /* Build configuration list for PBXNativeTarget "{TARGET_NAME}" */ = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{ID_TARGET_DEBUG} /* Debug */,
\t\t\t\t{ID_TARGET_RELEASE} /* Release */,
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};
/* End XCConfigurationList section */"""


def make_pbxproj() -> str:
    sections = [
        "// !$*UTF8*$!",
        "{",
        "\tarchiveVersion = 1;",
        "\tclasses = {",
        "\t};",
        "\tobjectVersion = 56;",
        "\tobjects = {",
        "",
        build_files_section(),
        "",
        file_reference_section(),
        "",
        frameworks_phase_section(),
        "",
        groups_section(),
        "",
        native_target_section(),
        "",
        project_section(),
        "",
        resources_phase_section(),
        "",
        sources_phase_section(),
        "",
        build_configuration_section(),
        "",
        configuration_list_section(),
        "\t};",
        f"\trootObject = {ID_PROJECT} /* Project object */;",
        "}",
        "",
    ]
    return "\n".join(sections)


def make_scheme() -> str:
    ref = f"""<BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{ID_TARGET}"
               BuildableName = "{TARGET_NAME}.app"
               BlueprintName = "{TARGET_NAME}"
               ReferencedContainer = "container:{TARGET_NAME}.xcodeproj">
            </BuildableReference>"""
    return f"""<?xml version="1.0" encoding="UTF-8"?>
<Scheme
   LastUpgradeVersion = "1500"
   version = "1.7">
   <BuildAction
      parallelizeBuildables = "YES"
      buildImplicitDependencies = "YES">
      <BuildActionEntries>
         <BuildActionEntry
            buildForTesting = "YES"
            buildForRunning = "YES"
            buildForProfiling = "YES"
            buildForArchiving = "YES"
            buildForAnalyzing = "YES">
            {ref}
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <TestAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      shouldUseLaunchSchemeArgsEnv = "YES">
      <Testables>
      </Testables>
   </TestAction>
   <LaunchAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      launchStyle = "0"
      useCustomWorkingDirectory = "NO"
      ignoresPersistentStateOnLaunch = "NO"
      debugDocumentVersioning = "YES"
      debugServiceExtension = "internal"
      allowLocationSimulation = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         {ref}
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction
      buildConfiguration = "Release"
      shouldUseLaunchSchemeArgsEnv = "YES"
      savedToolIdentifier = ""
      useCustomWorkingDirectory = "NO"
      debugDocumentVersioning = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         {ref}
      </BuildableProductRunnable>
   </ProfileAction>
   <AnalyzeAction
      buildConfiguration = "Debug">
   </AnalyzeAction>
   <ArchiveAction
      buildConfiguration = "Release"
      revealArchiveInOrganizer = "YES">
   </ArchiveAction>
</Scheme>
"""


def main() -> None:
    PROJECT_DIR.mkdir(parents=True, exist_ok=True)
    PBXPROJ.write_text(make_pbxproj(), encoding="utf-8")
    SCHEME.parent.mkdir(parents=True, exist_ok=True)
    SCHEME.write_text(make_scheme(), encoding="utf-8")

    # 输出前做一次 ID 长度自检
    for name, value in list(globals().items()):
        if name.startswith("ID_") and isinstance(value, str) and len(value) != 24:
            raise SystemExit(f"bad id length: {name} = {value}")

    print("project ->", PBXPROJ.relative_to(ROOT))
    print("scheme  ->", SCHEME.relative_to(ROOT))


if __name__ == "__main__":
    main()
