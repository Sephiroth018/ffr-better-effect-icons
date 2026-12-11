---@meta

-- The game's types the mod and its development tools read and write, with only the members they use. Each class is named after the
-- game's type.

---The members of `UDataTable` the mod uses, for a table whose rows are `T`; UE4SS's definitions type every row as
---`UScriptStruct`, which they don't declare.
---@class GameDataTable<T>
local GameDataTable = {}

---@param RowName string
---@param RowData T Copied into the table.
function GameDataTable:AddRow(RowName, RowData) end

---@param RowName string
---@return T?
function GameDataTable:FindRow(RowName) end

---@param Callback fun(RowName: string, RowData: T): boolean?
function GameDataTable:ForEachRow(Callback) end

---@class FGameplayTag
---@field TagName FName

---@class FVector2f
---@field X number
---@field Y number

---@class FBox2f
---@field min FVector2f
---@field max FVector2f
---@field bIsValid boolean

---@class FSlateBrush
---@field UVRegion FBox2f The part of the texture drawn, in texture coordinates from 0 to 1; used only when valid.
---@field ImageSize FVector2f The size the icon is drawn at, in slate units.

---The row struct of `DT_UnitStatusConditionBrush` and `CDT_SkillIcon`.
---@class FGameplayTagBrush
---@field Tag FGameplayTag
---@field Brush FSlateBrush

---When a skill's effect applies.
---@class FSKILL_CONDITION_DATA
---@field Condition integer `eSkillEffectActivationCondition`.
---@field param1 integer
---@field param2 integer
---@field param3 integer

---@class FSKILL_EFFECT_BUNDLE
---@field effectId integer An unused slot is -1.
---@field TargetType integer `eSkillTargetType`: `Self` 0, `Single` 1, `Group` 2, `Spread` 3, `All` 4, `Random` 5,
---`SkillTarget` 6, `SingleAndGroup` 7.
---@field targetRelation integer `eRelation`: `None` 0, `Friendlies` 1, `Enemies` 2, `All` 3.
---@field activeSkillAddTiming integer `eActiveSkillEffectTiming`.
---@field passiveSkillAddTiming integer `eSkillTiming`.
---@field conditionData FSKILL_CONDITION_DATA

---The row struct of `DT_SkillData`; `ID`, `Name`, `Description` and `SkillIcon` are inherited from
---`FSKILL_BASE_DATA`.
---@class FSKILL_DATA
---@field ID integer
---@field Name FText
---@field Description FText
---@field SkillIcon FGameplayTag
---@field skillEffectType integer `eSkillEffectType`.
---@field damageCalcType integer `eSkillDamageCalcType`.
---@field statusCondition integer `eUnitStatusCondition`.
---@field effectBundleList TArray<FSKILL_EFFECT_BUNDLE>
---@field skillAttrType integer `eSkillAttributeType`.
---@field isReflectPenetration boolean
---@field TargetType integer `eSkillTargetType`.
---@field defaultTargetRelation integer `eRelation`.
---@field isTargetIgnoreSelf boolean
---@field isSameRelationTargetingDisabled boolean
---@field isHostilityRelationTargetingDisabled boolean
---@field accuracy integer

---The row struct of `DT_SkillEffectData`.
---@class FSKILL_EFFECT_DATA
---@field ID integer
---@field statusCondition integer `eUnitStatusCondition`.
---@field EffectType integer `eSkillEffectType`.
---@field ParamList TArray<integer> The meaning of each parameter depends on `EffectType`.
---@field applyTiming integer `eSkillTiming`.
---@field proceedTiming integer `eSkillTiming`.
---@field effectEndActionNum integer
---@field isUnremovable boolean
---@field addProbability integer
---@field activationProbability integer
---@field activationCondition FSKILL_CONDITION_DATA

---A unit's continuing effect; each kind of effect is a subclass.
---@class UCPP_ContEffect : UObject
local UCPP_ContEffect = {}

---@return integer
function UCPP_ContEffect:GetLifeTurn() end

---@return integer # `eUnitStatusCondition`.
function UCPP_ContEffect:GetStatusCondition() end

---Assumed from its name: the header dump shows no return type.
---@return FSKILL_EFFECT_DATA
function UCPP_ContEffect:GetEffectData() end

---@class FUIStatusConditionProperty
---@field IconTag FGameplayTag `None` for a status effect without an icon.

---@class FUIStatusConditionOverrideProperty
---@field IconTag FGameplayTag
---@field bOverrideDisplay boolean
---@field bIsDisplay boolean Used only when `bOverrideDisplay` is set.
---@field bOverrideMinCountDisplay boolean
---@field MinCountDisplay integer

---@class UCPP_DA_UI_StatusCondition : UObject
---@field OverrideConditionPropertyMap TMap<integer, FUIStatusConditionOverrideProperty> Keyed by `eUnitStatusCondition`.
local UCPP_DA_UI_StatusCondition = {}

---@param StatusCondition integer `eUnitStatusCondition`.
---@return FUIStatusConditionProperty
function UCPP_DA_UI_StatusCondition:GetStatusConditionProperty(StatusCondition) end

---A unit's battle parameters; `m_ContEffectList` is inherited from `UCPP_UnitParameter`.
---@class UCPP_BtlUnitParameter : UObject
---@field m_ContEffectList TArray<UCPP_ContEffect> The unit's continuing effects.
local UCPP_BtlUnitParameter = {}

---@param statusCondition integer `eUnitStatusCondition`.
---@return integer # A percentage: 0 is no resistance, 100 is immune.
function UCPP_BtlUnitParameter:GetResistanceToStatusCondition(statusCondition) end

---Inherited from `UCPP_UnitParameter`.
---@param statusCondition integer `eUnitStatusCondition`.
---@return boolean
function UCPP_BtlUnitParameter:HasStatusCondition(statusCondition) end

---A unit's view model in battle; `ShortName` is inherited from `UCPP_VM_UnitParam`.
---@class UCPP_VM_BtlUnitParam : UObject
---@field ShortName FText
---@field UniqueID integer The unit's id in the battle, as target selection lists it.
---@field BtlUnitParam UCPP_BtlUnitParameter
---@field bIsAnalyzed boolean
---@field TargetSelectState integer `eSkillTargetSelectStateType`.
local UCPP_VM_BtlUnitParam = {}

---@return integer # `eRelation`.
function UCPP_VM_BtlUnitParam:GetRelation() end

---The battle's view model.
---@class UCPP_VM_Battle : UObject
---@field FocusSkillId integer -1 while no skill is focused.

---@class UWidget : UObject
---@field Slot UPanelSlot Reads as an invalid object for a widget tree's root.
local UWidget = {}

---@param InVisibility integer `ESlateVisibility`.
function UWidget:SetVisibility(InVisibility) end

---@return integer # `ESlateVisibility`.
function UWidget:GetVisibility() end

function UWidget:RemoveFromParent() end

---@class FVector2D
---@field X number
---@field Y number

---@class FLinearColor
---@field R number
---@field G number
---@field B number
---@field A number

---@class FMargin
---@field Left number
---@field Top number
---@field Right number
---@field Bottom number

---@class FAnchors
---@field Minimum FVector2D
---@field Maximum FVector2D

---@class FSlateColor
---@field SpecifiedColor FLinearColor
---@field ColorUseRule integer `ESlateColorStylingMode`.

---@class APlayerController : UObject

---@class UTextBlock : UWidget
local UTextBlock = {}

---@param InColorAndOpacity FSlateColor
function UTextBlock:SetColorAndOpacity(InColorAndOpacity) end

---@param InText FText
function UTextBlock:SetText(InText) end

---A panel's slot for one child.
---@class UPanelSlot : UObject
---@field Parent UPanelWidget
---@field Content UWidget

---@class UPanelWidget : UWidget
---@field Slots TArray<UPanelSlot>

---@class UWidgetTree : UObject
---@field RootWidget UWidget

---@class UUserWidget : UWidget
---@field WidgetTree UWidgetTree
---@field bIsFocusable boolean
local UUserWidget = {}

---@param ZOrder integer
function UUserWidget:AddToViewport(ZOrder) end

---A panel with one child.
---@class UContentWidget : UPanelWidget
local UContentWidget = {}

---@param Content UWidget
function UContentWidget:SetContent(Content) end

---@class UBorder : UContentWidget
local UBorder = {}

---@param InBrushColor FLinearColor
function UBorder:SetBrushColor(InBrushColor) end

---@param InPadding FMargin
function UBorder:SetPadding(InPadding) end

---@class UVerticalBoxSlot : UPanelSlot
local UVerticalBoxSlot = {}

---@param InPadding FMargin
function UVerticalBoxSlot:SetPadding(InPadding) end

---@class UVerticalBox : UPanelWidget
local UVerticalBox = {}

---@param Content UWidget
---@return UVerticalBoxSlot
function UVerticalBox:AddChildToVerticalBox(Content) end

---@class FAnchorData

---A canvas's slot for one child.
---@class UCanvasPanelSlot : UPanelSlot
---@field LayoutData FAnchorData
---@field bAutoSize boolean
---@field ZOrder integer
local UCanvasPanelSlot = {}

---@param InLayoutData FAnchorData
function UCanvasPanelSlot:SetLayout(InLayoutData) end

---@param InbAutoSize boolean
function UCanvasPanelSlot:SetAutoSize(InbAutoSize) end

---@param InZOrder integer
function UCanvasPanelSlot:SetZOrder(InZOrder) end

---@param InAnchors FAnchors
function UCanvasPanelSlot:SetAnchors(InAnchors) end

---@param InAlignment FVector2D
function UCanvasPanelSlot:SetAlignment(InAlignment) end

---Its `Slots` are `UCanvasPanelSlot` objects.
---@class UCanvasPanel : UPanelWidget
local UCanvasPanel = {}

---@param Content UWidget
---@return UCanvasPanelSlot
function UCanvasPanel:AddChildToCanvas(Content) end

---The default object of `UWidgetBlueprintLibrary`, whose functions are static.
---@class UWidgetBlueprintLibrary : UObject
local UWidgetBlueprintLibrary = {}

---Creates a widget of the class (`UWidgetBlueprintLibrary::Create`).
---@param WorldContextObject UObject
---@param WidgetType UClass A `UUserWidget` class.
---@param OwningPlayer UObject? An `APlayerController`.
---@return UWidget # A `UUserWidget` of the class.
function UWidgetBlueprintLibrary:Create(WorldContextObject, WidgetType, OwningPlayer) end

---@param PlayerController APlayerController
---@param InWidgetToFocus UWidget
---@param InMouseLockMode integer `EMouseLockMode`.
---@param bFlushInput boolean
function UWidgetBlueprintLibrary:SetInputMode_UIOnlyEx(
  PlayerController,
  InWidgetToFocus,
  InMouseLockMode,
  bFlushInput
)
end

---@param PlayerController APlayerController
---@param bFlushInput boolean
function UWidgetBlueprintLibrary:SetInputMode_GameOnly(PlayerController, bFlushInput) end

---The layout of the widgets over one unit in battle.
---@class UWBP_Btl_UnitUILayout_C : UObject
---@field CPP_VM_BtlUnitParam UCPP_VM_BtlUnitParam
---@field CPP_VM_Battle UCPP_VM_Battle
---@field EntryLayoutWidgetList TArray<UWidget>
---@field Canvas_Layout UCanvasPanel

---The looks of one kind of resistance in an enemy's prediction; the mod copies it and compares its texture.
---@class FUISkillResistPredictProperty
---@field Texture UObject A `UTexture2D`.

---The data asset with the looks of the enemies' predictions.
---@class UCPP_DA_BtlSkillResistPredict : UObject
---@field TypePropertyMap TMap<integer, FUISkillResistPredictProperty> Keyed by `eResistance`.

---Names a field of a view model whose change the widgets bound to it are told about.
---@class FFieldNotificationId
---@field FieldName FName

---The view model of an enemy's prediction of how it resists the focused skill.
---@class UCPP_VM_BtlSkillResistPredict : UObject
---@field TargetUnitParamVM UCPP_VM_BtlUnitParam
---@field SkillId integer -1 while no skill is focused.
---@field PredictProperty FUISkillResistPredictProperty
---@field bDisplay boolean
local UCPP_VM_BtlSkillResistPredict = {}

---Tells the widgets bound to the field that it changed (`UMVVMViewModelBase::K2_BroadcastFieldValueChanged`).
---@param FieldId FFieldNotificationId
function UCPP_VM_BtlSkillResistPredict:K2_BroadcastFieldValueChanged(FieldId) end

---The widget that shows an enemy's prediction above it; its view model is a `VM_BtlSkillResistPredict_C`, a Blueprint
---subclass of `UCPP_VM_BtlSkillResistPredict` that adds nothing.
---@class UWBP_BtlSkillResistPredict_C : UObject
---@field VM_BtlSkillResistPredict UCPP_VM_BtlSkillResistPredict

---The widget that draws a prediction's looks; the mod also creates one over each party member that shows Reflect.
---@class UWBP_BtlSkillResistPredictAppearance_C : UWidget
local UWBP_BtlSkillResistPredictAppearance_C = {}

---@param InProperty FUISkillResistPredictProperty
function UWBP_BtlSkillResistPredictAppearance_C:SetProperty(InProperty) end

---@class URichTextBlock : UWidget
---@field Text FText
---@field TextStyleSet UObject A `UDataTable`; reads as an invalid object when none is set.
---@field DecoratorClasses TArray<UClass>

---@class UCommonRichTextBlock : URichTextBlock
---@field DefaultTextStyleOverrideClass UClass A `UCommonTextStyle` class.

---What a tooltip describes.
---@class FActionKey
---@field Category integer `eActionCategory`: `None` 0, `Skill` 1, `Item` 2.
---@field ID integer

---@class FActionData
---@field Name FText
---@field Description FText

---The view model of a skill's tooltip.
---@class UCPP_VM_Tooltip_Skill : UObject
---@field ActionKey FActionKey
---@field ActionData FActionData

---The content of a skill's tooltip.
---@class UWBP_Tooltip_Skill_C : UUserWidget
---@field Text_Description UCommonRichTextBlock
---@field CPP_VM_Tooltip_Skill UCPP_VM_Tooltip_Skill

---The view model of the tooltip frame that holds a tooltip's content.
---@class UCPP_VM_Tooltip : UObject
---@field bDisplay boolean
---@field IsDisplayTooltip boolean
---@field bIsSuppressed boolean
---@field ActionKey FActionKey
---@field CurrentStyleTag FGameplayTag

---@class FUISkillTargetingSpec
---@field bFocusSingleTarget boolean
---@field bDecideSingleTarget boolean
---@field bEnableSpread boolean

---The view model of target selection in battle; the ids are the units' `UniqueID`.
---@class UCPP_VM_BtlCmdUnitSelect : UObject
---@field CmdSkillData FSKILL_DATA
---@field FocusBaseUniqueId integer
---@field targetUniqueIdList TArray<integer>
---@field SkillDefaultUniqueId integer
---@field SkillDefaultRelation integer `eRelation`.
---@field SkillTargetingSpec FUISkillTargetingSpec
---@field bCanBeAoE boolean
local UCPP_VM_BtlCmdUnitSelect = {}

---Assumed from its name: the header dump shows no return type.
---@return boolean
function UCPP_VM_BtlCmdUnitSelect:IsMultiTarget() end

---@class UDataTable
---@field RowStruct UObject A `UScriptStruct`, named without the C++ prefix `F`; invalid on the default object.

-- The row structs and nested structs `skill_source_census` reads skill ids from.

---The row struct of the unit tables.
---@class FUNIT_PARAMETER
---@field ID integer
---@field LevelParamId integer An `FUNIT_LEVEL_PARAMETER_LIST` row's `ID`.
---@field Category integer `eUnitCategory`: `Playable` 1, `Enemy` 2, `Boss` 3, `Vision` 4, `Beast` 5,
---`Uncategorized` 6, `Test` 7.

---@class FUNIT_LEVEL_PARAMETER_LIST
---@field ID integer
---@field DataTable UDataTable The level table, of `FUNIT_LEVEL_PARAMETER` rows.

---@class FUNIT_LEVEL_PARAMETER
---@field AddSkills TArray<integer>

---@class FSaveData_InitUnitData
---@field UnitId integer
---@field SkillList TArray<integer>

---@class FSaveData_InitGameData
---@field unitDataList TArray<FSaveData_InitUnitData>

---@class FTalkEventAbilityUnitSettings
---@field UnitId integer
---@field AddAbilities TArray<integer>
---@field UsableActiveAbilities TArray<integer>

---@class FTalkEventAbilitySettings
---@field UnitSettings TArray<FTalkEventAbilityUnitSettings>

---@class FTalkEventData
---@field InitUnitDataList TArray<FSaveData_InitUnitData>
---@field AbilitySettings FTalkEventAbilitySettings

---@class FTHROW_SKILL_ITEM_DATA
---@field SkillId integer

---@class FCONSUMABLES_ITEM_DATA
---@field SkillId integer
---@field throwSkillData FTHROW_SKILL_ITEM_DATA

---@class FSKILL_FEED_ITEM_DATA
---@field SkillId integer

---@class FSKILL_MIX_ITEM_DATA
---@field resultSkillId integer

---@class FVISION_MASTERY_DETAIL_DATA
---@field parameterType integer `eVisionMasteryParameterType`: `ActiveSkill` 1.
---@field params TArray<integer>

---@class FVISION_MASTERY_DATA
---@field detailData TArray<FVISION_MASTERY_DETAIL_DATA>

---@class FMAGIC_SWORD_DETAIL_DATA
---@field magicSwordSkillId integer
---@field acquiredSkillId integer

---@class FSKILL_GENERAL_DATA
---@field normalAttackSkills TArray<integer>
---@field equipperActionVisionSkills TArray<integer>
---@field beastSkillsOfClive TArray<integer>
---@field mechaboAttackSkills TArray<integer>
---@field wActionSkillId integer
---@field wArmsSkillId integer
---@field mimicSkillId integer
---@field quadraMagicSkillId integer
---@field twinCounterSkillId integer

---@class FBTL_UNIT_AI_SKILL_RAND_DATA
---@field SkillId integer

---@class FBTL_UNIT_AI_PARAMETER
---@field ID integer
---@field fightSkillId integer
---@field chaseSkillId integer
---@field skillRandData1 TArray<FBTL_UNIT_AI_SKILL_RAND_DATA>
---@field skillRandData2 TArray<FBTL_UNIT_AI_SKILL_RAND_DATA>
---@field counterSkillIdList TArray<integer>
---@field highRiskSkillIdList TArray<integer>

---@class FUNIT_BATTLE_CMD_DETAIL_DATA
---@field SkillId integer

---@class FUNIT_BATTLE_CMD_DATA
---@field ID integer
---@field detailData TArray<FUNIT_BATTLE_CMD_DETAIL_DATA>

---@class FSKILL_FIGHT_DATA
---@field UnitId integer
---@field skillIdList TArray<integer>

---@class FSKILL_LOAD_UNIT_DATA
---@field LoadSkillId integer
---@field LoadUnitIdList TArray<integer>
