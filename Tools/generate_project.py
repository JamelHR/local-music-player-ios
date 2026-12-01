#!/usr/bin/env python3
"""生成 Xcode 工程文件 project.pbxproj 与共享 scheme。"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
XCODEPROJ = ROOT / "LocalMusicPlayer.xcodeproj"
SHARED = XCODEPROJ / "xcshareddata" / "xcschemes"
SHARED.mkdir(parents=True, exist_ok=True)

PROJECT = "AA0000000000000000000001"
MAIN_GROUP = "AA0000000000000000000002"
PRODUCT_GROUP = "AA0000000000000000000003"
TARGET = "AA0000000000000000000004"
PROJ_CONF_LIST = "AA0000000000000000000005"
TARGET_CONF_LIST = "AA0000000000000000000006"
SOURCES_PHASE = "AA0000000000000000000007"
FRAMEWORKS_PHASE = "AA0000000000000000000008"
RESOURCES_PHASE = "AA0000000000000000000009"
APP_PRODUCT = "AA000000000000000000000A"
PROJ_DEBUG = "AA000000000000000000000B"
PROJ_RELEASE = "AA000000000000000000000C"
TARGET_DEBUG = "AA000000000000000000000D"
TARGET_RELEASE = "AA000000000000000000000E"

SOURCE_GROUP = "DD0000000000000000000001"
MODELS_GROUP = "DD0000000000000000000002"
AUDIO_GROUP = "DD0000000000000000000003"
VIEWS_GROUP = "DD0000000000000000000004"
RESOURCES_GROUP = "DD0000000000000000000005"

# (显示名, 相对 SOURCE_GROUP 的路径, 类型, 是否资源)
SOURCES = [
    ("LocalMusicPlayerApp.swift", "LocalMusicPlayerApp.swift", "sourcecode.swift", False),
    ("Song.swift", "Models/Song.swift", "sourcecode.swift", False),
    ("Lyrics.swift", "Models/Lyrics.swift", "sourcecode.swift", False),
    ("MusicLibrary.swift", "Models/MusicLibrary.swift", "sourcecode.swift", False),
    ("PlayerManager.swift", "Audio/PlayerManager.swift", "sourcecode.swift", False),
    ("Components.swift", "Views/Components.swift", "sourcecode.swift", False),
    ("ContentView.swift", "Views/ContentView.swift", "sourcecode.swift", False),
    ("LibraryView.swift", "Views/LibraryView.swift", "sourcecode.swift", False),
    ("SongsView.swift", "Views/SongsView.swift", "sourcecode.swift", False),
    ("NowPlayingView.swift", "Views/NowPlayingView.swift", "sourcecode.swift", False),
    ("QueueView.swift", "Views/QueueView.swift", "sourcecode.swift", False),
    ("ImportView.swift", "Views/ImportView.swift", "sourcecode.swift", False),
]
RESOURCES = [
    ("Assets.xcassets", "Resources/Assets.xcassets", "folder.assetcatalog", True),
    ("DemoMusic", "Resources/DemoMusic", "folder", True),
]
OTHER_FILES = [
    ("Info.plist", "Info.plist", "text.plist.xml"),
    ("LocalMusicPlayer.entitlements", "LocalMusicPlayer.entitlements", "text.plist.entitlements"),
]

file_refs = {}
build_files = []

def fid(n):
    return f"BB000000000000000000{n:04X}"

def bid(n):
    return f"CC000000000000000000{n:04X}"

idx = 1
for name, path, typ, *_ in SOURCES + RESOURCES + OTHER_FILES:
    file_refs[name] = fid(idx)
    idx += 1

for i, (name, _, _, _) in enumerate(SOURCES + RESOURCES, start=1):
    build_files.append((bid(i), file_refs[name], name))

# ---- 分组 ----
def group_children(prefix):
    items = []
    for name, _, _, _ in SOURCES + RESOURCES + OTHER_FILES:
        if name.startswith(prefix):
            items.append(file_refs[name])
    return items

groups = []
groups.append(f"""\t\t{SOURCE_GROUP} /* LocalMusicPlayer */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{MODELS_GROUP} /* Models */,
\t\t\t\t{AUDIO_GROUP} /* Audio */,
\t\t\t\t{VIEWS_GROUP} /* Views */,
\t\t\t\t{RESOURCES_GROUP} /* Resources */,
\t\t\t\t{file_refs['LocalMusicPlayerApp.swift']} /* LocalMusicPlayerApp.swift */,
\t\t\t\t{file_refs['Info.plist']} /* Info.plist */,
\t\t\t\t{file_refs['LocalMusicPlayer.entitlements']} /* LocalMusicPlayer.entitlements */,
\t\t\t);
\t\t\tpath = LocalMusicPlayer;
\t\t\tsourceTree = "<group>";
\t\t}};""")
groups.append(f"""\t\t{MODELS_GROUP} /* Models */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{file_refs['Song.swift']} /* Song.swift */,
\t\t\t\t{file_refs['Lyrics.swift']} /* Lyrics.swift */,
\t\t\t\t{file_refs['MusicLibrary.swift']} /* MusicLibrary.swift */,
\t\t\t);
\t\t\tsourceTree = "<group>";
\t\t}};""")
groups.append(f"""\t\t{AUDIO_GROUP} /* Audio */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{file_refs['PlayerManager.swift']} /* PlayerManager.swift */,
\t\t\t);
\t\t\tsourceTree = "<group>";
\t\t}};""")
groups.append(f"""\t\t{VIEWS_GROUP} /* Views */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{file_refs['Components.swift']} /* Components.swift */,
\t\t\t\t{file_refs['ContentView.swift']} /* ContentView.swift */,
\t\t\t\t{file_refs['LibraryView.swift']} /* LibraryView.swift */,
\t\t\t\t{file_refs['SongsView.swift']} /* SongsView.swift */,
\t\t\t\t{file_refs['NowPlayingView.swift']} /* NowPlayingView.swift */,
\t\t\t\t{file_refs['QueueView.swift']} /* QueueView.swift */,
\t\t\t\t{file_refs['ImportView.swift']} /* ImportView.swift */,
\t\t\t);
\t\t\tsourceTree = "<group>";
\t\t}};""")
groups.append(f"""\t\t{RESOURCES_GROUP} /* Resources */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{file_refs['Assets.xcassets']} /* Assets.xcassets */,
\t\t\t\t{file_refs['DemoMusic']} /* DemoMusic */,
\t\t\t);
\t\t\tsourceTree = "<group>";
\t\t}};""")

file_ref_sections = []
for name, path, typ, *_ in SOURCES + RESOURCES + OTHER_FILES:
    extra = ""
    if typ == "folder":
        extra = " includeInIndex = 1;"
    file_ref_sections.append(
        f"\t\t{file_refs[name]} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = {typ};{extra} path = \"{path}\"; sourceTree = \"<group>\"; }};"
    )

build_file_sections = []
for b, f, name in build_files:
    build_file_sections.append(f"\t\t{b} /* {name} in Resources */ = {{isa = PBXBuildFile; fileRef = {f} /* {name} */; }};")

sources_ids = ", ".join(b for b, _, n in build_files if not n.startswith("Assets") and not n.startswith("Demo"))
resources_ids = ", ".join(b for b, _, n in build_files if n.startswith("Assets") or n.startswith("Demo"))

pbxproj = f"""// !$*UTF8*$!
{{
\tarchiveVersion = 1;
\tclasses = {{
\t}};
\tobjectVersion = 56;
\tobjects = {{

/* Begin PBXBuildFile section */
{chr(10).join(build_file_sections)}
/* End PBXBuildFile section */

/* Begin PBXFileReference section */
{file_refs[APP_PRODUCT] if False else ''}
\t\t{APP_PRODUCT} /* LocalMusicPlayer.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = LocalMusicPlayer.app; sourceTree = BUILT_PRODUCTS_DIR; }};
{chr(10).join(file_ref_sections)}
/* End PBXFileReference section */

/* Begin PBXFrameworksBuildPhase section */
\t\t{FRAMEWORKS_PHASE} /* Frameworks */ = {{
\t\t\tisa = PBXFrameworksBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
/* End PBXFrameworksBuildPhase section */

/* Begin PBXGroup section */
\t\t{MAIN_GROUP} = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{SOURCE_GROUP} /* LocalMusicPlayer */,
\t\t\t\t{PRODUCT_GROUP} /* Products */,
\t\t\t);
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{PRODUCT_GROUP} /* Products */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{APP_PRODUCT} /* LocalMusicPlayer.app */,
\t\t\t);
\t\t\tname = Products;
\t\t\tsourceTree = "<group>";
\t\t}};
{chr(10).join(groups)}
/* End PBXGroup section */

/* Begin PBXNativeTarget section */
\t\t{TARGET} /* LocalMusicPlayer */ = {{
\t\t\tisa = PBXNativeTarget;
\t\t\tbuildConfigurationList = {TARGET_CONF_LIST} /* Build configuration list for PBXNativeTarget "LocalMusicPlayer" */;
\t\t\tbuildPhases = (
\t\t\t\t{SOURCES_PHASE} /* Sources */,
\t\t\t\t{FRAMEWORKS_PHASE} /* Frameworks */,
\t\t\t\t{RESOURCES_PHASE} /* Resources */,
\t\t\t);
\t\t\tbuildRules = (
\t\t\t);
\t\t\tdependencies = (
\t\t\t);
\t\t\tname = LocalMusicPlayer;
\t\t\tproductName = LocalMusicPlayer;
\t\t\tproductReference = {APP_PRODUCT} /* LocalMusicPlayer.app */;
\t\t\tproductType = "com.apple.product-type.application";
\t\t}};
/* End PBXNativeTarget section */

/* Begin PBXProject section */
\t\t{PROJECT} /* Project object */ = {{
\t\t\tisa = PBXProject;
\t\t\tattributes = {{
\t\t\t\tBuildIndependentTargetsInParallel = 1;
\t\t\t\tLastUpgradeCheck = 1500;
\t\t\t\tTargetAttributes = {{
\t\t\t\t\t{TARGET} = {{
\t\t\t\t\t\tCreatedOnToolsVersion = 15.0;
\t\t\t\t\t}};
\t\t\t\t}};
\t\t\t}};
\t\t\tbuildConfigurationList = {PROJ_CONF_LIST} /* Build configuration list for PBXProject "LocalMusicPlayer" */;
\t\t\tcompatibilityVersion = "Xcode 14.0";
\t\t\tdevelopmentRegion = en;
\t\t\thasScannedForEncodings = 0;
\t\t\tknownRegions = (
\t\t\t\ten,
\t\t\t\tBase,
\t\t\t);
\t\t\tmainGroup = {MAIN_GROUP};
\t\t\tproductRefGroup = {PRODUCT_GROUP} /* Products */;
\t\t\tprojectDirPath = "";
\t\t\tprojectRoot = "";
\t\t\ttargets = (
\t\t\t\t{TARGET} /* LocalMusicPlayer */,
\t\t\t);
\t\t}};
/* End PBXProject section */

/* Begin PBXResourcesBuildPhase section */
\t\t{RESOURCES_PHASE} /* Resources */ = {{
\t\t\tisa = PBXResourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t\t{resources_ids},
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
/* End PBXResourcesBuildPhase section */

/* Begin PBXSourcesBuildPhase section */
\t\t{SOURCES_PHASE} /* Sources */ = {{
\t\t\tisa = PBXSourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t\t{sources_ids},
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
/* End PBXSourcesBuildPhase section */

/* Begin XCBuildConfiguration section */
\t\t{PROJ_DEBUG} /* Debug */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;
\t\t\t\tCLANG_ANALYZER_NONNULL = YES;
\t\t\t\tCLANG_ENABLE_MODULES = YES;
\t\t\t\tCLANG_ENABLE_OBJC_ARC = YES;
\t\t\t\tCOPY_PHASE_STRIP = NO;
\t\t\t\tDEBUG_INFORMATION_FORMAT = dwarf;
\t\t\t\tENABLE_STRICT_OBJC_MSGSEND = YES;
\t\t\t\tENABLE_TESTABILITY = YES;
\t\t\t\tGCC_C_LANGUAGE_STANDARD = gnu17;
\t\t\t\tGCC_DYNAMIC_NO_PIC = NO;
\t\t\t\tGCC_NO_COMMON_BLOCKS = YES;
\t\t\t\tGCC_OPTIMIZATION_LEVEL = 0;
\t\t\t\tGCC_PREPROCESSOR_DEFINITIONS = (
\t\t\t\t\t"DEBUG=1",
\t\t\t\t\t"$(inherited)",
\t\t\t\t);
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 16.0;
\t\t\t\tMTL_ENABLE_DEBUG_INFO = INCLUDE_SOURCE;
\t\t\t\tMTL_FAST_MATH = YES;
\t\t\t\tONLY_ACTIVE_ARCH = YES;
\t\t\t\tSDKROOT = iphoneos;
\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = "DEBUG $(inherited)";
\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = "-Onone";
\t\t\t}};
\t\t\tname = Debug;
\t\t}};
\t\t{PROJ_RELEASE} /* Release */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;
\t\t\t\tCLANG_ANALYZER_NONNULL = YES;
\t\t\t\tCLANG_ENABLE_MODULES = YES;
\t\t\t\tCLANG_ENABLE_OBJC_ARC = YES;
\t\t\t\tCOPY_PHASE_STRIP = NO;
\t\t\t\tDEBUG_INFORMATION_FORMAT = "dwarf-with-dsym";
\t\t\t\tENABLE_NS_ASSERTIONS = NO;
\t\t\t\tENABLE_STRICT_OBJC_MSGSEND = YES;
\t\t\t\tGCC_C_LANGUAGE_STANDARD = gnu17;
\t\t\t\tGCC_NO_COMMON_BLOCKS = YES;
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 16.0;
\t\t\t\tMTL_ENABLE_DEBUG_INFO = NO;
\t\t\t\tMTL_FAST_MATH = YES;
\t\t\t\tSDKROOT = iphoneos;
\t\t\t\tSWIFT_COMPILATION_MODE = wholemodule;
\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = "-O";
\t\t\t\tVALIDATE_PRODUCT = YES;
\t\t\t}};
\t\t\tname = Release;
\t\t}};
\t\t{TARGET_DEBUG} /* Debug */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
\t\t\t\tASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
\t\t\t\tCODE_SIGN_ENTITLEMENTS = LocalMusicPlayer/LocalMusicPlayer.entitlements;
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tCURRENT_PROJECT_VERSION = 1;
\t\t\t\tDEVELOPMENT_TEAM = "";
\t\t\t\tGENERATE_INFOPLIST_FILE = NO;
\t\t\t\tINFOPLIST_FILE = LocalMusicPlayer/Info.plist;
\t\t\t\tINFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES;
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 16.0;
\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (
\t\t\t\t\t"$(inherited)",
\t\t\t\t\t"@executable_path/Frameworks",
\t\t\t\t);
\t\t\t\tMARKETING_VERSION = 1.0;
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.example.LocalMusicPlayer;
\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;
\t\t\t\tSWIFT_VERSION = 5.0;
\t\t\t\tTARGETED_DEVICE_FAMILY = "1,2";
\t\t\t}};
\t\t\tname = Debug;
\t\t}};
\t\t{TARGET_RELEASE} /* Release */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
\t\t\t\tASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
\t\t\t\tCODE_SIGN_ENTITLEMENTS = LocalMusicPlayer/LocalMusicPlayer.entitlements;
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tCURRENT_PROJECT_VERSION = 1;
\t\t\t\tDEVELOPMENT_TEAM = "";
\t\t\t\tGENERATE_INFOPLIST_FILE = NO;
\t\t\t\tINFOPLIST_FILE = LocalMusicPlayer/Info.plist;
\t\t\t\tINFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES;
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 16.0;
\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (
\t\t\t\t\t"$(inherited)",
\t\t\t\t\t"@executable_path/Frameworks",
\t\t\t\t);
\t\t\t\tMARKETING_VERSION = 1.0;
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.example.LocalMusicPlayer;
\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;
\t\t\t\tSWIFT_VERSION = 5.0;
\t\t\t\tTARGETED_DEVICE_FAMILY = "1,2";
\t\t\t}};
\t\t\tname = Release;
\t\t}};
/* End XCBuildConfiguration section */

/* Begin XCConfigurationList section */
\t\t{PROJ_CONF_LIST} /* Build configuration list for PBXProject "LocalMusicPlayer" */ = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{PROJ_DEBUG} /* Debug */,
\t\t\t\t{PROJ_RELEASE} /* Release */,
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};
\t\t{TARGET_CONF_LIST} /* Build configuration list for PBXNativeTarget "LocalMusicPlayer" */ = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{TARGET_DEBUG} /* Debug */,
\t\t\t\t{TARGET_RELEASE} /* Release */,
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};
/* End XCConfigurationList section */
\t}};
\trootObject = {PROJECT} /* Project object */;
}}
"""

(XCODEPROJ / "project.pbxproj").write_text(pbxproj, encoding="utf-8")

scheme = f"""<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="1500" version="1.7">
   <BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES">
      <BuildActionEntries>
         <BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES">
            <BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{TARGET}" BuildableName="LocalMusicPlayer.app" BlueprintName="LocalMusicPlayer" ReferencedContainer="container:LocalMusicPlayer.xcodeproj">
            </BuildableReference>
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <TestAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" shouldUseLaunchSchemeArgsEnv="YES">
      <Testables>
      </Testables>
   </TestAction>
   <LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" debugServiceExtension="internal" allowLocationSimulation="YES">
      <BuildableProductRunnable runnableDebuggingMode="0">
         <BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{TARGET}" BuildableName="LocalMusicPlayer.app" BlueprintName="LocalMusicPlayer" ReferencedContainer="container:LocalMusicPlayer.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction buildConfiguration="Release" shouldUseLaunchSchemeArgsEnv="YES" savedToolIdentifier="" useCustomWorkingDirectory="NO" debugDocumentVersioning="YES">
      <BuildableProductRunnable runnableDebuggingMode="0">
         <BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{TARGET}" BuildableName="LocalMusicPlayer.app" BlueprintName="LocalMusicPlayer" ReferencedContainer="container:LocalMusicPlayer.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </ProfileAction>
   <AnalyzeAction buildConfiguration="Debug">
   </AnalyzeAction>
   <ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES">
   </ArchiveAction>
</Scheme>
"""
(SHARED / "LocalMusicPlayer.xcscheme").write_text(scheme, encoding="utf-8")

print("generated:", XCODEPROJ / "project.pbxproj")
print("generated:", SHARED / "LocalMusicPlayer.xcscheme")
