#!/usr/bin/env python3
"""Generate the checked-in, dependency-free Xcode project with stable identifiers."""
from pathlib import Path
import hashlib, json, xml.etree.ElementTree as ET
root = Path(__file__).resolve().parent.parent
objects = {}
def key(name): return hashlib.sha256(name.encode()).hexdigest()[:24].upper()
def obj(label, **fields):
    identifier = key(label); objects[identifier] = fields; return identifier

def fileref(path, kind):
    return obj('file '+path, isa='PBXFileReference', path=path, sourceTree='<group>', lastKnownFileType=kind)

def phase(label, kind, names):
    files = [obj(label + ' ' + str(i), isa='PBXBuildFile', fileRef=f) for i, f in enumerate(names)]
    return obj(label, isa=kind, buildActionMask=2147483647, files=files, runOnlyForDeploymentPostprocessing=0)

def configs(name, settings):
    refs = []
    for cfg in ('Debug', 'Release'):
        s = dict(settings)
        if cfg == 'Debug': s.update(SWIFT_OPTIMIZATION_LEVEL='-Onone', SWIFT_ACTIVE_COMPILATION_CONDITIONS='DEBUG', ENABLE_TESTABILITY='YES', ONLY_ACTIVE_ARCH='YES', DEBUG_INFORMATION_FORMAT='dwarf')
        else: s.update(SWIFT_OPTIMIZATION_LEVEL='-O', DEBUG_INFORMATION_FORMAT='dwarf-with-dsym')
        refs.append(obj(name+cfg, isa='XCBuildConfiguration', name=cfg, buildSettings=s))
    return obj(name+' configurations', isa='XCConfigurationList', buildConfigurations=refs, defaultConfigurationName='Release', defaultConfigurationIsVisible=0)

sources = [fileref(path, 'sourcecode.swift') for path in ['AuthFlow/AuthFlowApp.swift', 'AuthFlow/Core/AuthDomain.swift','AuthFlow/Core/AuthSession.swift','AuthFlow/UI/AuthScreen.swift','AuthFlow/UI/SecureCodeField.swift','AuthFlow/Core/KeychainDemo.swift','AuthFlow/UI/KeychainDemoView.swift']]
resources = [fileref('AuthFlow/Resources/Assets.xcassets','folder.assetcatalog'), fileref('AuthFlow/Resources/PrivacyInfo.xcprivacy', 'text.xml')]
unit = fileref('Tests/Unit/AuthSessionTests.swift','sourcecode.swift')
ui = fileref('Tests/UI/AuthFlowUITests.swift','sourcecode.swift')
base = dict(SWIFT_VERSION='6.0', SWIFT_STRICT_CONCURRENCY='complete', SDKROOT='iphoneos', SUPPORTED_PLATFORMS='iphoneos iphonesimulator', IPHONEOS_DEPLOYMENT_TARGET='17.0', TARGETED_DEVICE_FAMILY='1,2', CODE_SIGN_STYLE='Automatic', MARKETING_VERSION='1.0', CURRENT_PROJECT_VERSION='1', GENERATE_INFOPLIST_FILE='YES', CLANG_ENABLE_MODULES='YES', ENABLE_USER_SCRIPT_SANDBOXING='YES')
project_id=key('project'); targets={}; products={}
def target(name, product, product_type, source_refs, resource_refs, settings, dependencies=()):
    prod=obj('product '+name, isa='PBXFileReference', explicitFileType='wrapper.application' if product.endswith('.app') else 'wrapper.cfbundle', path=product, includeInIndex=0, sourceTree='BUILT_PRODUCTS_DIR')
    products[name]=prod
    phases=[phase(name+' sources', 'PBXSourcesBuildPhase', source_refs), phase(name+' frameworks','PBXFrameworksBuildPhase',[]),phase(name+' resources','PBXResourcesBuildPhase',resource_refs)]
    deps=[]
    for dependency in dependencies:
        proxy=obj(name+' proxy '+dependency, isa='PBXContainerItemProxy',containerPortal=project_id,proxyType=1,remoteGlobalIDString=targets[dependency],remoteInfo=dependency)
        deps.append(obj(name+' dep '+dependency,isa='PBXTargetDependency',target=targets[dependency],targetProxy=proxy))
    t=obj('target '+name,isa='PBXNativeTarget',name=name,productName=name,productType=product_type,productReference=prod,buildConfigurationList=configs(name,dict(base,PRODUCT_NAME=name,**settings)),buildPhases=phases,buildRules=[],dependencies=deps)
    targets[name]=t;return t
app=target('AuthFlow','AuthFlow.app','com.apple.product-type.application',sources,resources,dict(PRODUCT_BUNDLE_IDENTIFIER='com.surfahub.authflow',ASSETCATALOG_COMPILER_APPICON_NAME='AppIcon',INFOPLIST_KEY_CFBundleDisplayName='AuthFlow',INFOPLIST_KEY_UIApplicationSceneManifest_Generation='YES',INFOPLIST_KEY_UILaunchScreen_Generation='YES',INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone='UIInterfaceOrientationPortrait UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight', INFOPLIST_KEY_UISupportedInterfaceOrientations_iPad='UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight',SKIP_INSTALL='NO'))
unit_id=target('AuthFlowTests','AuthFlowTests.xctest','com.apple.product-type.bundle.unit-test',[unit],[],dict(PRODUCT_BUNDLE_IDENTIFIER='com.surfahub.authflow.tests',TEST_HOST='$(BUILT_PRODUCTS_DIR)/AuthFlow.app/AuthFlow',BUNDLE_LOADER='$(TEST_HOST)',LD_RUNPATH_SEARCH_PATHS=['$(inherited)','@executable_path/Frameworks','@loader_path/Frameworks'],SKIP_INSTALL='YES'),['AuthFlow'])
ui_id=target('AuthFlowUITests','AuthFlowUITests.xctest','com.apple.product-type.bundle.ui-testing',[ui],[],dict(PRODUCT_BUNDLE_IDENTIFIER='com.surfahub.authflow.uitests',TEST_TARGET_NAME='AuthFlow',SKIP_INSTALL='YES'),['AuthFlow'])
product_group=obj('products',isa='PBXGroup',name='Products',children=list(products.values()),sourceTree='<group>')
main_group=obj('main group',isa='PBXGroup',children=sources+resources+[unit,ui,product_group],sourceTree='<group>')
obj('project',isa='PBXProject',attributes={'LastSwiftUpdateCheck':'2700','LastUpgradeCheck':'2700','BuildIndependentTargetsInParallel':'YES','TargetAttributes':{app:{'CreatedOnToolsVersion':'27.0'},unit_id:{'TestTargetID':app},ui_id:{'TestTargetID':app}}},buildConfigurationList=configs('project',base),compatibilityVersion='Xcode 14.0',developmentRegion='en',hasScannedForEncodings=0,knownRegions=['en','Base'],mainGroup=main_group,productRefGroup=product_group,projectDirPath='',projectRoot='',targets=list(targets.values()))
def op(x, d=0):
    indent='\t'*d
    if isinstance(x,dict):return '{\n'+''.join(indent+'\t'+op(k)+' = '+op(v,d+1)+';\n' for k,v in x.items())+indent+'}'
    if isinstance(x,list):return '(\n'+''.join(indent+'\t'+op(v,d+1)+',\n' for v in x)+indent+')'
    if isinstance(x,int):return str(x)
    return json.dumps(x)
(root/'AuthFlow.xcodeproj/project.pbxproj').write_text('// !$*UTF8*$!\n'+op(dict(archiveVersion=1,classes={},objectVersion=56,objects=objects,rootObject=project_id))+'\n')

def buildref(parent, name):
    return ET.SubElement(parent,'BuildableReference',BuildableIdentifier='primary',BlueprintIdentifier=targets[name],BuildableName=objects[products[name]]['path'],BlueprintName=name,ReferencedContainer='container:AuthFlow.xcodeproj')
scheme=ET.Element('Scheme',LastUpgradeVersion='2700',version='1.7')
entries=ET.SubElement(ET.SubElement(scheme,'BuildAction',parallelizeBuildables='YES',buildImplicitDependencies='YES'),'BuildActionEntries')
buildref(ET.SubElement(entries,'BuildActionEntry',buildForTesting='YES',buildForRunning='YES',buildForProfiling='YES',buildForArchiving='YES',buildForAnalyzing='YES'),'AuthFlow')
tests=ET.SubElement(ET.SubElement(scheme,'TestAction',buildConfiguration='Debug',selectedDebuggerIdentifier='Xcode.DebuggerFoundation.Debugger.LLDB',selectedLauncherIdentifier='Xcode.DebuggerFoundation.Launcher.LLDB',shouldUseLaunchSchemeArgsEnv='YES'),'Testables')
for name in ('AuthFlowTests','AuthFlowUITests'):buildref(ET.SubElement(tests,'TestableReference',skipped='NO'),name)
launch=ET.SubElement(scheme,'LaunchAction',buildConfiguration='Debug',selectedDebuggerIdentifier='Xcode.DebuggerFoundation.Debugger.LLDB',selectedLauncherIdentifier='Xcode.DebuggerFoundation.Launcher.LLDB',launchStyle='0',useCustomWorkingDirectory='NO',ignoresPersistentStateOnLaunch='NO',debugDocumentVersioning='YES',allowLocationSimulation='YES')
buildref(ET.SubElement(launch,'BuildableProductRunnable',runnableDebuggingMode='0'),'AuthFlow')
ET.SubElement(scheme,'ProfileAction',buildConfiguration='Release');ET.SubElement(scheme,'AnalyzeAction',buildConfiguration='Debug');ET.SubElement(scheme,'ArchiveAction',buildConfiguration='Release',revealArchiveInOrganizer='YES');ET.indent(scheme)
(root/'AuthFlow.xcodeproj/xcshareddata/xcschemes/AuthFlow.xcscheme').write_text(ET.tostring(scheme,encoding='unicode')+'\n')
