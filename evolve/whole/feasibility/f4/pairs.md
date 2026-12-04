## Pair 1: F1859 `EnergyPlus::PVWatts::PVWattsGenerator::setPlaneOfArrayIrradiance` / F1857 `EnergyPlus::PVWatts::PVWattsGenerator::setCellTemperature` (class size 2, 13 AST items)

renamed: {'field0': ('planeOfArrayIrradiance_', 'cellTemperature_'), 'param0': ('poa', 'cellTemp')}

literals differing: []

```cpp
    void PVWattsGenerator::setPlaneOfArrayIrradiance(Real64 poa)
    {
        planeOfArrayIrradiance_ = poa;
    }
```

```cpp
    void PVWattsGenerator::setCellTemperature(Real64 cellTemp)
    {
        cellTemperature_ = cellTemp;
    }
```

## Pair 2: F2451 `EnergyPlus::SQLite::NominalElectricEquipment::insertIntoSQLite` / F2457 `EnergyPlus::SQLite::NominalSteamEquipment::insertIntoSQLite` (class size 5, 234 AST items)

renamed: {}

literals differing: []

```cpp
bool SQLite::NominalElectricEquipment::insertIntoSQLite(sqlite3_stmt *insertStmt)
{
    sqliteBindInteger(insertStmt, 1, number);
    sqliteBindText(insertStmt, 2, name);
    sqliteBindForeignKey(insertStmt, 3, zonePtr);
    sqliteBindForeignKey(insertStmt, 4, sched->Num);
    sqliteBindDouble(insertStmt, 5, designLevel);
    sqliteBindDouble(insertStmt, 6, fractionLatent);
    sqliteBindDouble(insertStmt, 7, fractionRadiant);
    sqliteBindDouble(insertStmt, 8, fractionLost);
    sqliteBindDouble(insertStmt, 9, fractionConvected);
    sqliteBindText(insertStmt, 10, endUseSubcategory);

    int rc = sqliteStepCommand(insertStmt);
    bool validInsert = sqliteStepValidity(rc);
    sqliteResetCommand(insertStmt);
    return validInsert;
}
```

```cpp
bool SQLite::NominalSteamEquipment::insertIntoSQLite(sqlite3_stmt *insertStmt)
{
    sqliteBindInteger(insertStmt, 1, number);
    sqliteBindText(insertStmt, 2, name);
    sqliteBindForeignKey(insertStmt, 3, zonePtr);
    sqliteBindForeignKey(insertStmt, 4, sched->Num);
    sqliteBindDouble(insertStmt, 5, designLevel);
    sqliteBindDouble(insertStmt, 6, fractionLatent);
    sqliteBindDouble(insertStmt, 7, fractionRadiant);
    sqliteBindDouble(insertStmt, 8, fractionLost);
    sqliteBindDouble(insertStmt, 9, fractionConvected);
    sqliteBindText(insertStmt, 10, endUseSubcategory);

    int rc = sqliteStepCommand(insertStmt);
    bool validInsert = sqliteStepValidity(rc);
    sqliteResetCommand(insertStmt);
    return validInsert;
}
```

## Pair 3: F689 `EnergyPlus::DataSizing::TermUnitSizingData::applyTermUnitSizingCoolFlow` / F690 `EnergyPlus::DataSizing::TermUnitSizingData::applyTermUnitSizingHeatFlow` (class size 2, 129 AST items)

renamed: {'local0': ('coolFlowRatio', 'heatFlowRatio'), 'field0': ('SpecDesCoolSATRatio', 'SpecDesHeatSATRatio'), 'field1': ('SpecDesSensCoolingFrac', 'SpecDesSensHeatingFrac'), 'param0': ('coolFlowNoOA', 'heatFlowNoOA'), 'param1': ('coolFlowWithOA', 'heatFlowWithOA')}

literals differing: []

```cpp
Real64 TermUnitSizingData::applyTermUnitSizingCoolFlow(Real64 const coolFlowWithOA, // Cooling flow rate with MinOA limit applied
                                                       Real64 const coolFlowNoOA    // Cooling flow rate without MinOA limit applied
)
{
    // Apply DesignSpecification:AirTerminal:Sizing to cooling flow (could be vol flow or mass flow)
    Real64 coolFlowRatio = 1.0;
    if (this->SpecDesCoolSATRatio > 0.0) {
        coolFlowRatio = this->SpecDesSensCoolingFrac / this->SpecDesCoolSATRatio;
    } else {
        coolFlowRatio = this->SpecDesSensCoolingFrac;
    }
    Real64 adjustedFlow = coolFlowNoOA * coolFlowRatio + (coolFlowWithOA - coolFlowNoOA) * this->SpecMinOAFrac;
    return adjustedFlow;
}
```

```cpp
Real64 TermUnitSizingData::applyTermUnitSizingHeatFlow(Real64 const heatFlowWithOA, // Heating flow rate with MinOA limit applied
                                                       Real64 const heatFlowNoOA    // Heating flow rate without MinOA limit applied
)
{
    // Apply DesignSpecification:AirTerminal:Sizing to heating flow (could be vol flow or mass flow)
    Real64 heatFlowRatio = 1.0;
    if (this->SpecDesHeatSATRatio > 0.0) {
        heatFlowRatio = this->SpecDesSensHeatingFrac / this->SpecDesHeatSATRatio;
    } else {
        heatFlowRatio = this->SpecDesSensHeatingFrac;
    }
    Real64 adjustedFlow = heatFlowNoOA * heatFlowRatio + (heatFlowWithOA - heatFlowNoOA) * this->SpecMinOAFrac;
    return adjustedFlow;
}
```

## Pair 4: F6090 `EnergyPlus::WaterToAirHeatPumpSimple::GetCoilOutletNode` / F6089 `EnergyPlus::WaterToAirHeatPumpSimple::GetCoilInletNode` (class size 2, 269 AST items)

renamed: {'field2': ('AirOutletNodeNum', 'AirInletNodeNum')}

literals differing: []

```cpp
    int GetCoilOutletNode(EnergyPlusData &state,
                          std::string const &CoilType, // must match coil types in this module
                          std::string const &CoilName, // must match coil names for the coil type
                          bool &ErrorsFound            // set to true if problem
    )
    {

        // FUNCTION INFORMATION:
        //       AUTHOR         R. Raustad
        //       DATE WRITTEN   July 2007

        // PURPOSE OF THIS FUNCTION:
        // This function looks up the given coil and returns the outlet node.  If
        // incorrect coil type or name is given, ErrorsFound is returned as true and value is returned
        // as zero.

        // Return value
        int NodeNumber = 0; // returned outlet node of matched coil

        // FUNCTION LOCAL VARIABLE DECLARATIONS:
        int WhichCoil;

        // Obtains and Allocates WatertoAirHP related parameters from input file
        if (state.dataWaterToAirHeatPumpSimple->GetCoilsInputFlag) { // First time subroutine has been entered
            GetSimpleWatertoAirHPInput(state);
            state.dataWaterToAirHeatPumpSimple->GetCoilsInputFlag = false;
        }

        WhichCoil = Util::FindItemInList(CoilName, state.dataWaterToAirHeatPumpSimple->SimpleWatertoAirHP);
        if (WhichCoil != 0) {
            NodeNumber = state.dataWaterToAirHeatPumpSimple->SimpleWatertoAirHP(WhichCoil).AirOutletNodeNum;
        }

        if (WhichCoil == 0) {
            ShowSevereError(state, std::format(R"(Could not find CoilType="{}" with Name="{}")", CoilType, CoilName));
            ErrorsFound = true;
            NodeNumber = 0;
        }

        return NodeNumber;
    }
```

```cpp
    int GetCoilInletNode(EnergyPlusData &state,
                         std::string const &CoilType, // must match coil types in this module
                         std::string const &CoilName, // must match coil names for the coil type
                         bool &ErrorsFound            // set to true if problem
    )
    {

        // FUNCTION INFORMATION:
        //       AUTHOR         Linda Lawrie
        //       DATE WRITTEN   February 2006

        // PURPOSE OF THIS FUNCTION:
        // This function looks up the given coil and returns the inlet node.  If
        // incorrect coil type or name is given, ErrorsFound is returned as true and value is returned
        // as zero.

        // Return value
        int NodeNumber = 0; // returned outlet node of matched coil

        // FUNCTION LOCAL VARIABLE DECLARATIONS:
        int WhichCoil;

        // Obtains and Allocates WatertoAirHP related parameters from input file
        if (state.dataWaterToAirHeatPumpSimple->GetCoilsInputFlag) { // First time subroutine has been entered
            GetSimpleWatertoAirHPInput(state);
            state.dataWaterToAirHeatPumpSimple->GetCoilsInputFlag = false;
        }

        WhichCoil = Util::FindItemInList(CoilName, state.dataWaterToAirHeatPumpSimple->SimpleWatertoAirHP);
        if (WhichCoil != 0) {
            NodeNumber = state.dataWaterToAirHeatPumpSimple->SimpleWatertoAirHP(WhichCoil).AirInletNodeNum;
        }

        if (WhichCoil == 0) {
            ShowSevereError(state, std::format(R"(Could not find CoilType="{}" with Name="{}")", CoilType, CoilName));
            ErrorsFound = true;
            NodeNumber = 0;
        }

        return NodeNumber;
    }
```

## Pair 5: F6553 `todayWeatherOutDewPointAtTime` / F6554 `todayWeatherOutBarometricPressureAtTime` (class size 2, 252 AST items)

renamed: {'field1': ('OutDewPointTemp', 'OutBaroPress')}

literals differing: []

```cpp
Real64 todayWeatherOutDewPointAtTime(EnergyPlusState state, int hour, int timeStepNum)
{
    auto *thisState = static_cast<EnergyPlus::EnergyPlusData *>(state);
    int iHour = hour + 1;
    if ((iHour > 0) && (iHour <= EnergyPlus::Constant::iHoursInDay) && (timeStepNum > 0) && (timeStepNum <= thisState->dataGlobal->TimeStepsInHour)) {
        return thisState->dataWeather->wvarsHrTsToday(timeStepNum, iHour).OutDewPointTemp;
    }
    ShowSevereError(*thisState, "Invalid return from weather lookup, check hour and time step argument values are in range.");
    thisState->dataPluginManager->apiErrorFlag = true;
    return 0.0;
}
```

```cpp
Real64 todayWeatherOutBarometricPressureAtTime(EnergyPlusState state, int hour, int timeStepNum)
{
    auto *thisState = static_cast<EnergyPlus::EnergyPlusData *>(state);
    int iHour = hour + 1;
    if ((iHour > 0) && (iHour <= EnergyPlus::Constant::iHoursInDay) && (timeStepNum > 0) && (timeStepNum <= thisState->dataGlobal->TimeStepsInHour)) {
        return thisState->dataWeather->wvarsHrTsToday(timeStepNum, iHour).OutBaroPress;
    }
    ShowSevereError(*thisState, "Invalid return from weather lookup, check hour and time step argument values are in range.");
    thisState->dataPluginManager->apiErrorFlag = true;
    return 0.0;
}
```

## Pair 6: F4087 `EnergyPlus::HVACHXAssistedCoolingCoil::GetCoilOutletNode` / F4085 `EnergyPlus::HVACHXAssistedCoolingCoil::GetCoilInletNode` (class size 2, 269 AST items)

renamed: {'field3': ('HXAssistedCoilOutletNodeNum', 'HXAssistedCoilInletNodeNum')}

literals differing: [('"GetCoilOutletNode: Could not find Coil, Type=\\"{}\\" Name=\\"{}"', '"GetCoilInletNode: Could not find Coil, Type=\\"{}\\" Name=\\"{}\\""')]

```cpp
    int GetCoilOutletNode(EnergyPlusData &state,
                          std::string_view CoilType,   // must match coil types in this module
                          std::string const &CoilName, // must match coil names for the coil type
                          bool &ErrorsFound            // set to true if problem
    )
    {

        // FUNCTION INFORMATION:
        //       AUTHOR         R. Raustad
        //       DATE WRITTEN   August 2006

        // PURPOSE OF THIS FUNCTION:
        // This function looks up the given coil and returns the outlet node number.  If
        // incorrect coil type or name is given, ErrorsFound is returned as true and node number is returned
        // as zero.

        // Obtains and allocates HXAssistedCoolingCoil related parameters from input file
        if (state.dataHVACAssistedCC->GetCoilsInputFlag) { // First time subroutine has been called, get input data
            // Get the HXAssistedCoolingCoil input
            GetHXAssistedCoolingCoilInput(state);
            state.dataHVACAssistedCC->GetCoilsInputFlag =
                false; // Set logic flag to disallow getting the input data on future calls to this subroutine
        }

        int WhichCoil = 0;
        if (state.dataHVACAssistedCC->TotalNumHXAssistedCoils > 0) {
            WhichCoil = Util::FindItem(CoilName, state.dataHVACAssistedCC->HXAssistedCoil);
        }

        if (WhichCoil != 0) {
            return state.dataHVACAssistedCC->HXAssistedCoil(WhichCoil).HXAssistedCoilOutletNodeNum;
        }
        ShowSevereError(state, std::format("GetCoilOutletNode: Could not find Coil, Type=\"{}\" Name=\"{}", CoilType, CoilName));
        ErrorsFound = true;
        return 0;
    }
```

```cpp
    int GetCoilInletNode(EnergyPlusData &state,
                         std::string_view CoilType,   // must match coil types in this module
                         std::string const &CoilName, // must match coil names for the coil type
                         bool &ErrorsFound            // set to true if problem
    )
    {

        // FUNCTION INFORMATION:
        //       AUTHOR         Linda Lawrie
        //       DATE WRITTEN   February 2006

        // PURPOSE OF THIS FUNCTION:
        // This function looks up the given coil and returns the inlet node number.  If
        // incorrect coil type or name is given, ErrorsFound is returned as true and node number is returned
        // as zero.

        // Obtains and allocates HXAssistedCoolingCoil related parameters from input file
        if (state.dataHVACAssistedCC->GetCoilsInputFlag) { // First time subroutine has been called, get input data
            // Get the HXAssistedCoolingCoil input
            GetHXAssistedCoolingCoilInput(state);
            state.dataHVACAssistedCC->GetCoilsInputFlag =
                false; // Set logic flag to disallow getting the input data on future calls to this subroutine
        }

        int WhichCoil = 0;
        if (state.dataHVACAssistedCC->TotalNumHXAssistedCoils > 0) {
            WhichCoil = Util::FindItem(CoilName, state.dataHVACAssistedCC->HXAssistedCoil);
        }

        if (WhichCoil != 0) {
            return state.dataHVACAssistedCC->HXAssistedCoil(WhichCoil).HXAssistedCoilInletNodeNum;
        }
        ShowSevereError(state, std::format("GetCoilInletNode: Could not find Coil, Type=\"{}\" Name=\"{}\"", CoilType, CoilName));
        ErrorsFound = true;
        return 0;
    }
```

## Pair 7: F2570 `EnergyPlus::SimulationManagerData::init_state` / F587 `EnergyPlus::CurveManagerData::init_state` (class size 2, 29 AST items)

renamed: {'func0': ('EnergyPlus::SimulationManager::OpenOutputFiles', 'EnergyPlus::Curve::GetCurveInput'), 'func1': ('EnergyPlus::SimulationManager::GetProjectData', 'EnergyPlus::Curve::GetPressureSystemInput')}

literals differing: []

```cpp
    void init_state(EnergyPlusData &state) override
    {
        SimulationManager::OpenOutputFiles(state);
        SimulationManager::GetProjectData(state);
    }
```

```cpp
    void init_state(EnergyPlusData &state) override
    {
        Curve::GetCurveInput(state);
        Curve::GetPressureSystemInput(state);
    }
```

## Pair 8: F3335 `EnergyPlus::Convect::CalcMoWITTForcedLeeward` / F3334 `EnergyPlus::Convect::CalcMoWITTForcedWindward` (class size 2, 53 AST items)

renamed: {}

literals differing: [('3.55', '3.26'), ('0.617', '0.89')]

```cpp
Real64 CalcMoWITTForcedLeeward(Real64 const WindAtZ)
{
    Real64 constexpr wind_fac(3.55);  // = a, Constant, W/(m2K(m/s)^b)
    Real64 constexpr wind_exp(0.617); // = b
    return wind_fac * std::pow(WindAtZ, wind_exp);
}
```

```cpp
Real64 CalcMoWITTForcedWindward(Real64 const WindAtZ)
{
    Real64 constexpr wind_fac(3.26); // = a, Constant, W/(m2K(m/s)^b)
    Real64 constexpr wind_exp(0.89); // = b
    return wind_fac * std::pow(WindAtZ, wind_exp);
}
```

## Pair 9: F2218 `EnergyPlus::RefrigeratedCase::RefrigCompressorData::reset_init` / F20 `EnergyPlus::ACtoDCConverter::reinitZoneGainsAtBeginEnvironment` (class size 5, 15 AST items)

renamed: {'field0': ('ElecConsumption', 'qdotConvZone_'), 'field1': ('Power', 'qdotRadZone_')}

literals differing: []

```cpp
        void reset_init()
        {
            ElecConsumption = 0.0;
            Power = 0.0;
        }
```

```cpp
void ACtoDCConverter::reinitZoneGainsAtBeginEnvironment()
{
    qdotConvZone_ = 0.0;
    qdotRadZone_ = 0.0;
}
```

## Pair 10: F6188 `EnergyPlus::WindowAC::GetWindowACZoneInletAirNode` / F6189 `EnergyPlus::WindowAC::GetWindowACOutAirNode` (class size 2, 119 AST items)

renamed: {'field2': ('AirOutNode', 'OutsideAirNode')}

literals differing: []

```cpp
    int GetWindowACZoneInletAirNode(EnergyPlusData &state, int const WindACNum)
    {

        // FUNCTION INFORMATION:
        //       AUTHOR         B Griffith
        //       DATE WRITTEN   Dec  2006

        // PURPOSE OF THIS FUNCTION:
        // lookup function for zone inlet node
        if (state.dataWindowAC->GetWindowACInputFlag) {
            GetWindowAC(state);
            state.dataWindowAC->GetWindowACInputFlag = false;
        }

        auto const &windAC = state.dataWindowAC->WindAC(WindACNum);
        return windAC.AirOutNode;
    }
```

```cpp
    int GetWindowACOutAirNode(EnergyPlusData &state, int const WindACNum)
    {

        // FUNCTION INFORMATION:
        //       AUTHOR         B Griffith
        //       DATE WRITTEN   Dec  2006

        // PURPOSE OF THIS FUNCTION:
        // lookup function for OA inlet node

        if (state.dataWindowAC->GetWindowACInputFlag) {
            GetWindowAC(state);
            state.dataWindowAC->GetWindowACInputFlag = false;
        }

        auto const &windAC = state.dataWindowAC->WindAC(WindACNum);
        return windAC.OutsideAirNode;
    }
```

## Pair 11: F2269 `EnergyPlus::ResultsFramework::DataFrame::setVariablesScanned` / F2281 `EnergyPlus::ResultsFramework::MeterVariable::setMeterOnly` (class size 4, 13 AST items)

renamed: {'field0': ('VariablesScanned', 'meter_only')}

literals differing: []

```cpp
    void DataFrame::setVariablesScanned(bool state)
    {
        VariablesScanned = state;
    }
```

```cpp
    void MeterVariable::setMeterOnly(bool state)
    {
        meter_only = state;
    }
```

## Pair 12: F3296 `EnergyPlus::Convect::CalcKhalifaEq3WallAwayFromHeat` / F3300 `EnergyPlus::Convect::CalcKhalifaEq7Ceiling` (class size 6, 38 AST items)

renamed: {}

literals differing: [('2.07', '3.10'), ('0.23', '0.17')]

```cpp
Real64 CalcKhalifaEq3WallAwayFromHeat(Real64 const DeltaTemp) // [C] temperature difference between surface and air
{

    // FUNCTION INFORMATION:
    //       AUTHOR         Brent Griffith
    //       DATE WRITTEN   Jul 2010

    // PURPOSE OF THIS FUNCTION:
    // Calculate model equation for Khalifa's Eq 3 for Walls Away From Heat

    // METHODOLOGY EMPLOYED:
    // isolate function for equation.

    // REFERENCES:
    // Khalifa AJN. 1989 Heat transfer processes in buildings. Ph.D. Thesis,
    //   University of Wales College of Cardiff, Cardiff, UK.
    // Equations actually from Beausoleil-Morrison 2000 who referenced Khalifa
    // Beausoleil-Morrison, I. 2000. The adaptive coupling of heat and
    //  air flow modeling within dynamic whole-building simulations.
    //  PhD. Thesis. University of Strathclyde, Glasgow, UK.

    return 2.07 * std::pow(std::abs(DeltaTemp), 0.23);
}
```

```cpp
Real64 CalcKhalifaEq7Ceiling(Real64 const DeltaTemp) // [C] temperature difference between surface and air
{

    // FUNCTION INFORMATION:
    //       AUTHOR         Brent Griffith
    //       DATE WRITTEN   Jul 2010

    // PURPOSE OF THIS FUNCTION:
    // Calculate model equation for Khalifa's Eq 7 for ceilings

    // REFERENCES:
    // Khalifa AJN. 1989 Heat transfer processes in buildings. Ph.D. Thesis,
    //   University of Wales College of Cardiff, Cardiff, UK.
    // Equations actually from Beausoleil-Morrison 2000 who referenced Khalifa
    // Beausoleil-Morrison, I. 2000. The adaptive coupling of heat and
    //  air flow modeling within dynamic whole-building simulations.
    //  PhD. Thesis. University of Strathclyde, Glasgow, UK.

    return 3.10 * std::pow(std::abs(DeltaTemp), 0.17);
}
```

## Pair 13: F4561 `EnergyPlus::MixedAir::GetOACompType` / F4560 `EnergyPlus::MixedAir::GetOACompName` (class size 2, 127 AST items)

renamed: {'field1': ('ComponentType', 'ComponentName')}

literals differing: []

```cpp
std::string GetOACompType(EnergyPlusData &state,
                          int const OASysNum, // OA Sys Number
                          int const InListNum // In-list Number
)
{

    // FUNCTION INFORMATION:
    //       AUTHOR         Heejin Cho
    //       DATE WRITTEN   November 2010

    // PURPOSE OF THIS FUNCTION:
    // After making sure get input is done, the number of heating coils in the OA System is returned.

    if (state.dataMixedAir->GetOASysInputFlag) {
        GetOutsideAirSysInputs(state);
        state.dataMixedAir->GetOASysInputFlag = false;
    }

    return state.dataAirLoop->OutsideAirSys(OASysNum).ComponentType(InListNum);
}
```

```cpp
std::string GetOACompName(EnergyPlusData &state,
                          int const OASysNum, // OA Sys Number
                          int const InListNum // In-list Number
)
{

    // FUNCTION INFORMATION:
    //       AUTHOR         Heejin Cho
    //       DATE WRITTEN   November 2010

    // PURPOSE OF THIS FUNCTION:
    // After making sure get input is done, the number of heating coils in the OA System is returned.

    if (state.dataMixedAir->GetOASysInputFlag) {
        GetOutsideAirSysInputs(state);
        state.dataMixedAir->GetOASysInputFlag = false;
    }

    return state.dataAirLoop->OutsideAirSys(OASysNum).ComponentName(InListNum);
}
```

## Pair 14: F6650 `callbackEndOfZoneTimeStepBeforeZoneReporting` / F6666 `callbackUnitarySystemSizing` (class size 17, 68 AST items)

renamed: {'enum0': ('EnergyPlus::EMSManager::EMSCallFrom::EndZoneTimestepBeforeZoneReporting', 'EnergyPlus::EMSManager::EMSCallFrom::UnitarySystemSizing')}

literals differing: []

```cpp
void callbackEndOfZoneTimeStepBeforeZoneReporting(EnergyPlusState state, void (*f)(EnergyPlusState))
{
    auto *thisState = reinterpret_cast<EnergyPlus::EnergyPlusData *>(state); // NOLINT(cppcoreguidelines-pro-type-reinterpret-cast)
    EnergyPlus::PluginManagement::registerNewCallback(*thisState, EnergyPlus::EMSManager::EMSCallFrom::EndZoneTimestepBeforeZoneReporting, f);
}
```

```cpp
void callbackUnitarySystemSizing(EnergyPlusState state, void (*f)(EnergyPlusState))
{
    auto *thisState = reinterpret_cast<EnergyPlus::EnergyPlusData *>(state); // NOLINT(cppcoreguidelines-pro-type-reinterpret-cast)
    EnergyPlus::PluginManagement::registerNewCallback(*thisState, EnergyPlus::EMSManager::EMSCallFrom::UnitarySystemSizing, f);
}
```

## Pair 15: F5871 `EnergyPlus::UserDefinedComponents::GetUserDefinedCoilAirInletNode` / F5872 `EnergyPlus::UserDefinedComponents::GetUserDefinedCoilAirOutletNode` (class size 2, 324 AST items)

renamed: {'param4': ('CoilAirInletNode', 'CoilAirOutletNode'), 'field3': ('InletNodeNum', 'OutletNodeNum')}

literals differing: []

```cpp
    void GetUserDefinedCoilAirInletNode(
        EnergyPlusData &state, std::string const &CoilName, int &CoilAirInletNode, bool &ErrorsFound, std::string const &CurrentModuleObject)
    {

        // SUBROUTINE INFORMATION:
        //       AUTHOR         Richard Raustad
        //       DATE WRITTEN   July 2015
        //       MODIFIED       na
        //       RE-ENGINEERED  na

        // PURPOSE OF THIS SUBROUTINE:
        // This subroutine gets a given user defined Cooling Coil's air inlet node -- issues error message if that
        // coil is not a legal user defined Cooling Coil and sets air node to 0, otherwise, returns inlet air node number.

        int CoilIndex;

        // Obtains and allocates TESCoil related parameters from input file
        if (state.dataUserDefinedComponents->GetInput) { // First time subroutine has been called, get input data
            GetUserDefinedComponents(state);
            state.dataUserDefinedComponents->GetInput = false; // Set logic flag to disallow getting the input data on future calls to this subroutine
        }

        if (state.dataUserDefinedComponents->NumUserCoils > 0) {
            CoilIndex = Util::FindItem(CoilName, state.dataUserDefinedComponents->UserCoil, state.dataUserDefinedComponents->NumUserCoils);
        } else {
            CoilIndex = 0;
        }

        if (CoilIndex == 0) {
            ShowSevereError(state, std::format("{}, GetTESCoilIndex: TES Cooling Coil not found={}", CurrentModuleObject, CoilName));
            ErrorsFound = true;
            CoilAirInletNode = 0;
        } else {
            CoilAirInletNode = state.dataUserDefinedComponents->UserCoil(CoilIndex).AirConnections[primaryConnIdx].InletNodeNum;
        }
    }
```

```cpp
    void GetUserDefinedCoilAirOutletNode(
        EnergyPlusData &state, std::string const &CoilName, int &CoilAirOutletNode, bool &ErrorsFound, std::string const &CurrentModuleObject)
    {

        // SUBROUTINE INFORMATION:
        //       AUTHOR         Richard Raustad
        //       DATE WRITTEN   July 2015
        //       MODIFIED       na
        //       RE-ENGINEERED  na

        // PURPOSE OF THIS SUBROUTINE:
        // This subroutine gets a given user defined Cooling Coil's air outlet node -- issues error message if that
        // coil is not a legal user defined Cooling Coil and sets air node to 0, otherwise, returns outlet air node number.

        int CoilIndex;

        // Obtains and allocates TESCoil related parameters from input file
        if (state.dataUserDefinedComponents->GetInput) { // First time subroutine has been called, get input data
            GetUserDefinedComponents(state);
            state.dataUserDefinedComponents->GetInput = false; // Set logic flag to disallow getting the input data on future calls to this subroutine
        }

        if (state.dataUserDefinedComponents->NumUserCoils > 0) {
            CoilIndex = Util::FindItem(CoilName, state.dataUserDefinedComponents->UserCoil, state.dataUserDefinedComponents->NumUserCoils);
        } else {
            CoilIndex = 0;
        }

        if (CoilIndex == 0) {
            ShowSevereError(state, std::format("{}, GetTESCoilIndex: TES Cooling Coil not found={}", CurrentModuleObject, CoilName));
            ErrorsFound = true;
            CoilAirOutletNode = 0;
        } else {
            CoilAirOutletNode = state.dataUserDefinedComponents->UserCoil(CoilIndex).AirConnections[primaryConnIdx].OutletNodeNum;
        }
    }
```

## Pair 16: F5902 `EnergyPlus::ShowRecurringWarningErrorAtEnd` / F5900 `EnergyPlus::ShowRecurringSevereErrorAtEnd` (class size 2, 130 AST items)

renamed: {'field0': ('TotalWarningErrors', 'TotalSevereErrors')}

literals differing: [('" ** Warning ** "', '" ** Severe  ** "')]

```cpp
void ShowRecurringWarningErrorAtEnd(EnergyPlusData &state,
                                    std::string const &Message, // Message automatically written to "error file" at end of simulation
                                    int &MsgIndex,              // Recurring message index, if zero, next available index is assigned
                                    Real64 const val,
                                    std::string const &units // optional char string (<=15 length) of units for sum value
)
{

    // SUBROUTINE INFORMATION:
    //       AUTHOR         Michael J. Witte
    //       DATE WRITTEN   August 2004

    // PURPOSE OF THIS SUBROUTINE:
    // This subroutine stores a recurring ErrorMessage with a Warning designation
    // for output at the end of the simulation with automatic tracking of number
    // of occurrences and optional tracking of associated min, max, and sum values

    // METHODOLOGY EMPLOYED:
    // Calls StoreRecurringErrorMessage utility routine.

    // INTERFACE BLOCK SPECIFICATIONS
    //  Use for recurring "warning" error messages shown once at end of simulation
    //  with count of occurrences and optional max, min, sum

    const std::string lookup = " ** Warning ** " + Message;

#ifdef DEBUG_MSG_INDEX
    DetectIncorrectMsgIndex(state, lookup, MsgIndex);
#endif

    ++state.dataErrTracking->TotalWarningErrors;
    StoreRecurringErrorMessage(state, lookup, MsgIndex, val, val, _, units, units, "");
}
```

```cpp
void ShowRecurringSevereErrorAtEnd(EnergyPlusData &state,
                                   std::string const &Message, // Message automatically written to "error file" at end of simulation
                                   int &MsgIndex,              // Recurring message index, if zero, next available index is assigned
                                   Real64 const val,
                                   std::string const &units // optional char string (<=15 length) of units for sum value
)
{

    // SUBROUTINE INFORMATION:
    //       AUTHOR         Michael J. Witte
    //       DATE WRITTEN   August 2004

    // PURPOSE OF THIS SUBROUTINE:
    // This subroutine stores a recurring ErrorMessage with a Severe designation
    // for output at the end of the simulation with automatic tracking of number
    // of occurrences and optional tracking of associated min, max, and sum values

    // METHODOLOGY EMPLOYED:
    // Calls StoreRecurringErrorMessage utility routine.

    // INTERFACE BLOCK SPECIFICATIONS
    //  Use for recurring "severe" error messages shown once at end of simulation
    //  with count of occurrences and optional max, min, sum

    const std::string lookup = " ** Severe  ** " + Message;

#ifdef DEBUG_MSG_INDEX
    DetectIncorrectMsgIndex(state, lookup, MsgIndex);
#endif

    ++state.dataErrTracking->TotalSevereErrors;
    StoreRecurringErrorMessage(state, lookup, MsgIndex, val, val, _, units, units, "");
}
```

## Pair 17: F2069 `EnergyPlus::PlantPipingSystemsManager::CartesianCell::ZNormalArea` / F2067 `EnergyPlus::PlantPipingSystemsManager::CartesianCell::XNormalArea` (class size 3, 25 AST items)

renamed: {'func0': ('EnergyPlus::PlantPipingSystemsManager::CartesianCell::width', 'EnergyPlus::PlantPipingSystemsManager::CartesianCell::depth')}

literals differing: []

```cpp
        Real64 inline ZNormalArea() const
        {
            return this->width() * this->height();
        }
```

```cpp
        Real64 inline XNormalArea() const
        {
            return this->depth() * this->height();
        }
```

## Pair 18: F5918 `EnergyPlus::ShowSevereCustomField` / F5924 `EnergyPlus::ShowWarningCustomField` (class size 2, 112 AST items)

renamed: {'func0': ('EnergyPlus::ShowSevereError', 'EnergyPlus::ShowWarningError')}

literals differing: []

```cpp
void ShowSevereCustomField(
    EnergyPlusData &state, ErrorObjectHeader const &eoh, std::string_view fieldName, std::string_view fieldValue, std::string_view msg)
{
    ShowSevereError(state, std::format("{}: {} = {}", eoh.routineName, eoh.objectType, eoh.objectName));
    ShowContinueError(state, std::format("{} = {}, {}", fieldName, fieldValue, msg));
}
```

```cpp
void ShowWarningCustomField(
    EnergyPlusData &state, ErrorObjectHeader const &eoh, std::string_view fieldName, std::string_view fieldValue, std::string_view msg)
{
    ShowWarningError(state, std::format("{}: {} = {}", eoh.routineName, eoh.objectType, eoh.objectName));
    ShowContinueError(state, std::format("{} = {}, {}", fieldName, fieldValue, msg));
}
```

## Pair 19: F6089 `EnergyPlus::WaterToAirHeatPumpSimple::GetCoilInletNode` / F6090 `EnergyPlus::WaterToAirHeatPumpSimple::GetCoilOutletNode` (class size 2, 269 AST items)

renamed: {'field2': ('AirInletNodeNum', 'AirOutletNodeNum')}

literals differing: []

```cpp
    int GetCoilInletNode(EnergyPlusData &state,
                         std::string const &CoilType, // must match coil types in this module
                         std::string const &CoilName, // must match coil names for the coil type
                         bool &ErrorsFound            // set to true if problem
    )
    {

        // FUNCTION INFORMATION:
        //       AUTHOR         Linda Lawrie
        //       DATE WRITTEN   February 2006

        // PURPOSE OF THIS FUNCTION:
        // This function looks up the given coil and returns the inlet node.  If
        // incorrect coil type or name is given, ErrorsFound is returned as true and value is returned
        // as zero.

        // Return value
        int NodeNumber = 0; // returned outlet node of matched coil

        // FUNCTION LOCAL VARIABLE DECLARATIONS:
        int WhichCoil;

        // Obtains and Allocates WatertoAirHP related parameters from input file
        if (state.dataWaterToAirHeatPumpSimple->GetCoilsInputFlag) { // First time subroutine has been entered
            GetSimpleWatertoAirHPInput(state);
            state.dataWaterToAirHeatPumpSimple->GetCoilsInputFlag = false;
        }

        WhichCoil = Util::FindItemInList(CoilName, state.dataWaterToAirHeatPumpSimple->SimpleWatertoAirHP);
        if (WhichCoil != 0) {
            NodeNumber = state.dataWaterToAirHeatPumpSimple->SimpleWatertoAirHP(WhichCoil).AirInletNodeNum;
        }

        if (WhichCoil == 0) {
            ShowSevereError(state, std::format(R"(Could not find CoilType="{}" with Name="{}")", CoilType, CoilName));
            ErrorsFound = true;
            NodeNumber = 0;
        }

        return NodeNumber;
    }
```

```cpp
    int GetCoilOutletNode(EnergyPlusData &state,
                          std::string const &CoilType, // must match coil types in this module
                          std::string const &CoilName, // must match coil names for the coil type
                          bool &ErrorsFound            // set to true if problem
    )
    {

        // FUNCTION INFORMATION:
        //       AUTHOR         R. Raustad
        //       DATE WRITTEN   July 2007

        // PURPOSE OF THIS FUNCTION:
        // This function looks up the given coil and returns the outlet node.  If
        // incorrect coil type or name is given, ErrorsFound is returned as true and value is returned
        // as zero.

        // Return value
        int NodeNumber = 0; // returned outlet node of matched coil

        // FUNCTION LOCAL VARIABLE DECLARATIONS:
        int WhichCoil;

        // Obtains and Allocates WatertoAirHP related parameters from input file
        if (state.dataWaterToAirHeatPumpSimple->GetCoilsInputFlag) { // First time subroutine has been entered
            GetSimpleWatertoAirHPInput(state);
            state.dataWaterToAirHeatPumpSimple->GetCoilsInputFlag = false;
        }

        WhichCoil = Util::FindItemInList(CoilName, state.dataWaterToAirHeatPumpSimple->SimpleWatertoAirHP);
        if (WhichCoil != 0) {
            NodeNumber = state.dataWaterToAirHeatPumpSimple->SimpleWatertoAirHP(WhichCoil).AirOutletNodeNum;
        }

        if (WhichCoil == 0) {
            ShowSevereError(state, std::format(R"(Could not find CoilType="{}" with Name="{}")", CoilType, CoilName));
            ErrorsFound = true;
            NodeNumber = 0;
        }

        return NodeNumber;
    }
```

## Pair 20: F3865 `EnergyPlus::FanCoilUnits::GetFanCoilOutAirNode` / F3864 `EnergyPlus::FanCoilUnits::GetFanCoilZoneInletAirNode` (class size 2, 160 AST items)

renamed: {'field2': ('OutsideAirNode', 'AirOutNode')}

literals differing: []

```cpp
    int GetFanCoilOutAirNode(EnergyPlusData &state, int const FanCoilNum)
    {

        // FUNCTION INFORMATION:
        //       AUTHOR         B Griffith
        //       DATE WRITTEN   Dec  2006

        // PURPOSE OF THIS FUNCTION:
        // lookup function for OA inlet node for ventilation rate reporting

        if (state.dataFanCoilUnits->GetFanCoilInputFlag) {
            GetFanCoilUnits(state);
            state.dataFanCoilUnits->GetFanCoilInputFlag = false;
        }

        if (FanCoilNum > 0 && FanCoilNum <= state.dataFanCoilUnits->NumFanCoils) {
            return state.dataFanCoilUnits->FanCoil(FanCoilNum).OutsideAirNode;
        }

        return 0;
    }
```

```cpp
    int GetFanCoilZoneInletAirNode(EnergyPlusData &state, int const FanCoilNum)
    {

        // FUNCTION INFORMATION:
        //       AUTHOR         B Griffith
        //       DATE WRITTEN   Dec  2006

        // PURPOSE OF THIS FUNCTION:
        // lookup function for OA inlet node for ventilation rate reporting

        if (state.dataFanCoilUnits->GetFanCoilInputFlag) {
            GetFanCoilUnits(state);
            state.dataFanCoilUnits->GetFanCoilInputFlag = false;
        }

        if (FanCoilNum > 0 && FanCoilNum <= state.dataFanCoilUnits->NumFanCoils) {
            return state.dataFanCoilUnits->FanCoil(FanCoilNum).AirOutNode;
        }

        return 0;
    }
```

## Pair 21: F4475 `EnergyPlus::InternalHeatGains::SumInternalRadiationGainsByTypes` / F4473 `EnergyPlus::InternalHeatGains::SumReturnAirConvectionGainsByTypes` (class size 4, 686 AST items)

renamed: {'local0': ('SumRadiationGainRate', 'SumReturnAirGainRate'), 'field4': ('RadiantGainRate', 'ReturnAirConvGainRate')}

literals differing: []

```cpp
    Real64
    SumInternalRadiationGainsByTypes(EnergyPlusData &state,
                                     int const ZoneNum,                                         // zone index pointer for which zone to sum gains for
                                     std::span<const DataHeatBalance::IntGainType> GainTypeARR, // variable length 1-d array of enum valued gain types
                                     int const spaceIndex)                                      // space index pointer, sum gains only for this space
    {

        // SUBROUTINE INFORMATION:
        //       AUTHOR         B. Griffith
        //       DATE WRITTEN   Dec. 2011

        // PURPOSE OF THIS SUBROUTINE:
        // worker routine for summing a subset of the internal gain types

        // Return value
        Real64 SumRadiationGainRate(0.0);

        int NumberOfTypes = GainTypeARR.size();

        // TODO MJW: This could be refactored to avoid duplicate code, but for now . . . .
        if (spaceIndex > 0) {
            for (int DeviceNum = 1; DeviceNum <= state.dataHeatBal->spaceIntGainDevices(spaceIndex).numberOfDevices; ++DeviceNum) {
                for (int TypeNum = 0; TypeNum < NumberOfTypes; ++TypeNum) {
                    if (state.dataHeatBal->spaceIntGainDevices(spaceIndex).device(DeviceNum).CompType == GainTypeARR[TypeNum]) {
                        SumRadiationGainRate += state.dataHeatBal->spaceIntGainDevices(spaceIndex).device(DeviceNum).RadiantGainRate;
                    }
                }
            }
        } else {
            for (int spaceNum : state.dataHeatBal->Zone(ZoneNum).spaceIndexes) {
                if (state.dataHeatBal->spaceIntGainDevices(spaceNum).numberOfDevices == 0) {
                    continue;
                }
                for (int DeviceNum = 1; DeviceNum <= state.dataHeatBal->spaceIntGainDevices(spaceNum).numberOfDevices; ++DeviceNum) {
                    for (int TypeNum = 0; TypeNum < NumberOfTypes; ++TypeNum) {
                        if (state.dataHeatBal->spaceIntGainDevices(spaceNum).device(DeviceNum).CompType == GainTypeARR[TypeNum]) {
                            SumRadiationGainRate += state.dataHeatBal->spaceIntGainDevices(spaceNum).device(DeviceNum).RadiantGainRate;
                        }
                    }
                }
            }
        }

        return SumRadiationGainRate;
    }
```

```cpp
    Real64 SumReturnAirConvectionGainsByTypes(
        EnergyPlusData &state,
        int const ZoneNum,                                         // zone index pointer for which zone to sum gains for
        std::span<const DataHeatBalance::IntGainType> GainTypeARR, // variable length 1-d array of integer valued gain types
        int const spaceIndex                                       // space index pointer, sum gains only for this space
    )
    {

        // SUBROUTINE INFORMATION:
        //       AUTHOR         B. Griffith
        //       DATE WRITTEN   Nov. 2011

        // PURPOSE OF THIS SUBROUTINE:
        // worker routine for summing a subset of the internal gain types

        // Return value
        Real64 SumReturnAirGainRate(0.0);

        int NumberOfTypes = GainTypeARR.size();

        // TODO MJW: This could be refactored to avoid duplicate code, but for now . . . .
        if (spaceIndex > 0) {
            for (int DeviceNum = 1; DeviceNum <= state.dataHeatBal->spaceIntGainDevices(spaceIndex).numberOfDevices; ++DeviceNum) {
                for (int TypeNum = 0; TypeNum < NumberOfTypes; ++TypeNum) {
                    if (state.dataHeatBal->spaceIntGainDevices(spaceIndex).device(DeviceNum).CompType == GainTypeARR[TypeNum]) {
                        SumReturnAirGainRate += state.dataHeatBal->spaceIntGainDevices(spaceIndex).device(DeviceNum).ReturnAirConvGainRate;
                    }
                }
            }
        } else {
            for (int spaceNum : state.dataHeatBal->Zone(ZoneNum).spaceIndexes) {
                if (state.dataHeatBal->spaceIntGainDevices(spaceNum).numberOfDevices == 0) {
                    continue;
                }

                for (int DeviceNum = 1; DeviceNum <= state.dataHeatBal->spaceIntGainDevices(spaceNum).numberOfDevices; ++DeviceNum) {
                    for (int TypeNum = 0; TypeNum < NumberOfTypes; ++TypeNum) {

                        if (state.dataHeatBal->spaceIntGainDevices(spaceNum).device(DeviceNum).CompType == GainTypeARR[TypeNum]) {
                            SumReturnAirGainRate += state.dataHeatBal->spaceIntGainDevices(spaceNum).device(DeviceNum).ReturnAirConvGainRate;
                        }
                    }
                }
            }
        }

        return SumReturnAirGainRate;
    }
```

## Pair 22: F2241 `EnergyPlus::RefrigeratedCase::SecondaryLoopData::reset_init` / F2216 `EnergyPlus::RefrigeratedCase::RefrigCaseData::reset_init_accum` (class size 2, 33 AST items)

renamed: {'field0': ('TotalCoolingLoad', 'DefrostEnergy'), 'field1': ('PumpPowerTotal', 'StockingEnergy'), 'field2': ('PumpElecEnergyTotal', 'WarmEnvEnergy'), 'field3': ('ReceiverZoneHeatGain', 'KgFrost'), 'field4': ('DistPipeZoneHeatGain', 'StoredEnergy')}

literals differing: []

```cpp
        void reset_init()
        {
            TotalCoolingLoad = 0.0;
            PumpPowerTotal = 0.0;
            PumpElecEnergyTotal = 0.0;
            ReceiverZoneHeatGain = 0.0;
            DistPipeZoneHeatGain = 0.0;
        }
```

```cpp
        void reset_init_accum()
        {
            DefrostEnergy = 0.0;
            StockingEnergy = 0.0;
            WarmEnvEnergy = 0.0;
            KgFrost = 0.0;
            StoredEnergy = 0.0;
        }
```

## Pair 23: F4614 `EnergyPlus::OutdoorAirUnit::GetOutdoorAirUnitZoneInletNode` / F4613 `EnergyPlus::OutdoorAirUnit::GetOutdoorAirUnitOutAirNode` (class size 3, 176 AST items)

renamed: {'local0': ('GetOutdoorAirUnitZoneInletNode', 'GetOutdoorAirUnitOutAirNode'), 'field2': ('AirOutletNode', 'OutsideAirNode')}

literals differing: []

```cpp
    int GetOutdoorAirUnitZoneInletNode(EnergyPlusData &state, int const OAUnitNum)
    {

        // FUNCTION INFORMATION:
        //       AUTHOR         B Griffith
        //       DATE WRITTEN   Dec  2006
        //       MODIFIED       na
        //       RE-ENGINEERED  na

        // PURPOSE OF THIS FUNCTION:
        // lookup function for OA inlet node

        // Return value
        int GetOutdoorAirUnitZoneInletNode = 0;

        if (state.dataOutdoorAirUnit->GetOutdoorAirUnitInputFlag) {
            OutdoorAirUnit::GetOutdoorAirUnitInputs(state);
            state.dataOutdoorAirUnit->GetOutdoorAirUnitInputFlag = false;
        }

        if (OAUnitNum > 0 && OAUnitNum <= state.dataOutdoorAirUnit->NumOfOAUnits) {
            GetOutdoorAirUnitZoneInletNode = state.dataOutdoorAirUnit->OutAirUnit(OAUnitNum).AirOutletNode;
        }

        return GetOutdoorAirUnitZoneInletNode;
    }
```

```cpp
    int GetOutdoorAirUnitOutAirNode(EnergyPlusData &state, int const OAUnitNum)
    {

        // FUNCTION INFORMATION:
        //       AUTHOR         B Griffith
        //       DATE WRITTEN   Dec  2006
        //       MODIFIED       na
        //       RE-ENGINEERED  na

        // PURPOSE OF THIS FUNCTION:
        // lookup function for OA inlet node

        // Return value
        int GetOutdoorAirUnitOutAirNode = 0;

        if (state.dataOutdoorAirUnit->GetOutdoorAirUnitInputFlag) {
            OutdoorAirUnit::GetOutdoorAirUnitInputs(state);
            state.dataOutdoorAirUnit->GetOutdoorAirUnitInputFlag = false;
        }

        if (OAUnitNum > 0 && OAUnitNum <= state.dataOutdoorAirUnit->NumOfOAUnits) {
            GetOutdoorAirUnitOutAirNode = state.dataOutdoorAirUnit->OutAirUnit(OAUnitNum).OutsideAirNode;
        }

        return GetOutdoorAirUnitOutAirNode;
    }
```

## Pair 24: F930 `EnergyPlus::ElectricTransformer::getLossRateForOutputPower` / F931 `EnergyPlus::ElectricTransformer::getLossRateForInputPower` (class size 2, 23 AST items)

renamed: {'param1': ('powerOutOfTransformer', 'powerIntoTransformer')}

literals differing: []

```cpp
Real64 ElectricTransformer::getLossRateForOutputPower(EnergyPlusData &state, Real64 const powerOutOfTransformer)
{
    manageTransformers(state, powerOutOfTransformer);
    return totalLossRate_;
}
```

```cpp
Real64 ElectricTransformer::getLossRateForInputPower(EnergyPlusData &state, Real64 const powerIntoTransformer)
{
    manageTransformers(state, powerIntoTransformer);
    return totalLossRate_;
}
```

## Pair 25: F3294 `EnergyPlus::Convect::CalcAlamdariHammondVerticalWall` / F3290 `EnergyPlus::Convect::CalcAlamdariHammondUnstableHorizontal` (class size 2, 93 AST items)

renamed: {'param1': ('Height', 'HydraulicDiameter')}

literals differing: [('1.5', '1.4'), ('1.23', '1.63')]

```cpp
Real64 CalcAlamdariHammondVerticalWall(Real64 const DeltaTemp, // [C] temperature difference between surface and air
                                       Real64 const Height)
{

    // FUNCTION INFORMATION:
    //       AUTHOR         Brent Griffith
    //       DATE WRITTEN   Jul 2010

    // PURPOSE OF THIS FUNCTION:
    // Calculate model equation for Alamdari and Hammond
    // This function only for the vertical wall surfaces

    // METHODOLOGY EMPLOYED:
    // isolate function for equation.

    // REFERENCES:
    // Alamdari, F. and G.P. Hammond. 1983. Improved data correlations
    // for buoyancy-driven convection in rooms.  Building Services Engineering
    // Research & Technology. Vol. 4, No. 3.

    return std::pow(pow_6(1.5 * std::pow(std::abs(DeltaTemp) / Height, 0.25)) + (1.23 * pow_2(DeltaTemp)),
                    1.0 / 6.0); // Tuned pow_6( std::pow( std::abs( DeltaTemp ), 1.0/3.0 ) ) changed to pow_2( DeltaTemp )
}
```

```cpp
Real64 CalcAlamdariHammondUnstableHorizontal(Real64 const DeltaTemp,        // [C] temperature difference between surface and air
                                             Real64 const HydraulicDiameter // [m] characteristic size, = (4 * area) / perimeter
)
{

    // FUNCTION INFORMATION:
    //       AUTHOR         Brent Griffith
    //       DATE WRITTEN   Jul 2010

    // PURPOSE OF THIS FUNCTION:
    // Calculate model equation for Alamdari and Hammond
    // This function only for the Unstable heat flow direction for horizontal surfaces

    // REFERENCES:
    // Alamdari, F. and G.P. Hammond. 1983. Improved data correlations
    // for buoyancy-driven convection in rooms.  Building Services Engineering
    // Research & Technology. Vol. 4, No. 3.

    return std::pow(pow_6(1.4 * std::pow(std::abs(DeltaTemp) / HydraulicDiameter, 0.25)) + (1.63 * pow_2(DeltaTemp)),
                    1.0 / 6.0); // Tuned pow_6( std::pow( std::abs( DeltaTemp ), 1.0/3.0 ) ) changed to pow_2( DeltaTemp )
}
```

## Pair 26: F6207 `EnergyPlus::WindowComplexManager::SkyWeight` / F6208 `EnergyPlus::WindowComplexManager::SkyGndWeight` (class size 2, 33 AST items)

renamed: {}

literals differing: []

```cpp
    Real64 SkyWeight([[maybe_unused]] Vector const &DirVec) // Direction of the element to be weighted
    {

        // FUNCTION INFORMATION:
        //       AUTHOR         Joe Klems
        //       DATE WRITTEN   June 2011
        //       MODIFIED       na
        //       RE-ENGINEERED  na

        // PURPOSE OF THIS FUNCTION:
        // Search a one-dimensional array for a given value, returning the index of the element equal to the value, if
        //   found, or zero

        using namespace Vectors;

        // Return value
        Real64 Wt; // Weight

        Wt = 1.0;

        // To do:  figure out how to weight sky elements to reproduce the current E+ assumptions
        //  Possibly one will need to calculated average DH transmittance for isotropic sky and
        //  horizon separately and then later average according to sky conditions.  Then a completely
        //  different scheme for daylight.  For now: rays that reach sky equally weighted in calculating
        //  transmittance, rays passing through surfaces with scheduled transmittance are neglected.

        return Wt;
    }
```

```cpp
    Real64 SkyGndWeight([[maybe_unused]] Vector const &PosVec) // x,y,z(=0) of ground intersection pt
    {

        // FUNCTION INFORMATION:
        //       AUTHOR         Joe Klems
        //       DATE WRITTEN   June 2011
        //       MODIFIED       na
        //       RE-ENGINEERED  na

        // PURPOSE OF THIS FUNCTION:
        // Search a one-dimensional array for a given value, returning the index of the element equal to the value, if
        //   found, or zero

        using namespace Vectors;

        // Return value
        Real64 Wt; // Weight

        Wt = 1.0;

        //  At present, equally weights all ground rays for calculation of the complex window transmittance for
        //  sky radiation reflected from ground.  This does not take into account shading of the ground.
        //  The correct procedure would be to generate a set of rays to the sky and see which do not intersect
        //  surfaces, as is done in the reflection manager.  However, this would increase computational load.
        //  Given that equal weighting, by averaging the transmittance only over rays that come from the ground,
        //  already produces a more accurate ground transmittance than the existing method, it is at least questionable
        //  whether the more detailed procedure would produce enough improvement in accuracy to make up for
        //  the additional calculation time.  Therefore a more detailed treatment is deferred until there is some
        //  experience with the new method to determine whether further detail is warranted.

        return Wt;
    }
```

## Pair 27: F4920 `EnergyPlus::PlantManager::fillPlantToplogySplitterRow2` / F4921 `EnergyPlus::PlantManager::fillPlantToplogyMixerRow2` (class size 2, 326 AST items)

renamed: {'field3': ('pdchTopPlantSplitName2', 'pdchTopPlantMixName2'), 'param5': ('splitterName', 'mixerName')}

literals differing: []

```cpp
void fillPlantToplogySplitterRow2(EnergyPlusData &state,
                                  const std::string_view &loopType,
                                  const std::string_view &loopName,
                                  const std::string_view &side,
                                  const std::string_view &splitterName,
                                  int &rowCounter)
{
    auto &orp = state.dataOutRptPredefined;
    // s->pdchTopPlantSplitName2 = newPreDefColumn(state, s->pdstTopPlantLoop2, "Splitter Name");
    OutputReportPredefined::PreDefTableEntry(state, orp->pdchTopPlantLoopType2, std::format("{}", rowCounter), loopType);
    OutputReportPredefined::PreDefTableEntry(state, orp->pdchTopPlantLoopName2, std::format("{}", rowCounter), loopName);
    OutputReportPredefined::PreDefTableEntry(state, orp->pdchTopPlantSide2, std::format("{}", rowCounter), side);
    OutputReportPredefined::PreDefTableEntry(state, orp->pdchTopPlantSplitName2, std::format("{}", rowCounter), splitterName);
}
```

```cpp
void fillPlantToplogyMixerRow2(EnergyPlusData &state,
                               const std::string_view &loopType,
                               const std::string_view &loopName,
                               const std::string_view &side,
                               const std::string_view &mixerName,
                               int &rowCounter)
{
    auto &orp = state.dataOutRptPredefined;
    // s->pdchTopPlantMixName2 = newPreDefColumn(state, s->pdstTopPlantLoop2, "Mixer Name");
    OutputReportPredefined::PreDefTableEntry(state, orp->pdchTopPlantLoopType2, std::format("{}", rowCounter), loopType);
    OutputReportPredefined::PreDefTableEntry(state, orp->pdchTopPlantLoopName2, std::format("{}", rowCounter), loopName);
    OutputReportPredefined::PreDefTableEntry(state, orp->pdchTopPlantSide2, std::format("{}", rowCounter), side);
    OutputReportPredefined::PreDefTableEntry(state, orp->pdchTopPlantMixName2, std::format("{}", rowCounter), mixerName);
}
```

## Pair 28: F6545 `currentEnvironmentNum` / F6527 `year` (class size 8, 49 AST items)

renamed: {'field0': ('CurEnvirNum', 'Year')}

literals differing: []

```cpp
int currentEnvironmentNum(EnergyPlusState state)
{
    const auto *thisState = static_cast<EnergyPlus::EnergyPlusData *>(state);
    return thisState->dataEnvrn->CurEnvirNum;
}
```

```cpp
int year(EnergyPlusState state)
{
    const auto *thisState = static_cast<EnergyPlus::EnergyPlusData *>(state);
    return thisState->dataEnvrn->Year;
}
```

## Pair 29: F6555 `todayWeatherOutRelativeHumidityAtTime` / F6567 `tomorrowWeatherOutDewPointAtTime` (class size 21, 252 AST items)

renamed: {'field1': ('OutRelHum', 'OutDewPointTemp'), 'field2': ('wvarsHrTsToday', 'wvarsHrTsTomorrow')}

literals differing: []

```cpp
Real64 todayWeatherOutRelativeHumidityAtTime(EnergyPlusState state, int hour, int timeStepNum)
{
    auto *thisState = static_cast<EnergyPlus::EnergyPlusData *>(state);
    const int iHour = hour + 1;
    if ((iHour > 0) && (iHour <= EnergyPlus::Constant::iHoursInDay) && (timeStepNum > 0) && (timeStepNum <= thisState->dataGlobal->TimeStepsInHour)) {
        return thisState->dataWeather->wvarsHrTsToday(timeStepNum, iHour).OutRelHum;
    }
    ShowSevereError(*thisState, "Invalid return from weather lookup, check hour and time step argument values are in range.");
    thisState->dataPluginManager->apiErrorFlag = true;
    return 0.0;
}
```

```cpp
Real64 tomorrowWeatherOutDewPointAtTime(EnergyPlusState state, int hour, int timeStepNum)
{
    auto *thisState = static_cast<EnergyPlus::EnergyPlusData *>(state);
    const int iHour = hour + 1;
    if ((iHour > 0) && (iHour <= EnergyPlus::Constant::iHoursInDay) && (timeStepNum > 0) && (timeStepNum <= thisState->dataGlobal->TimeStepsInHour)) {
        return thisState->dataWeather->wvarsHrTsTomorrow(timeStepNum, iHour).OutDewPointTemp;
    }
    ShowSevereError(*thisState, "Invalid return from weather lookup, check hour and time step argument values are in range.");
    thisState->dataPluginManager->apiErrorFlag = true;
    return 0.0;
}
```

## Pair 30: F6278 `EnergyPlus::WindowEquivalentLayer::RB_SWP` / F6281 `EnergyPlus::WindowEquivalentLayer::IS_SWP` (class size 2, 267 AST items)

renamed: {'enum0': ('EnergyPlus::DataWindowEquivalentLayer::LayerType::ROLLB', 'EnergyPlus::DataWindowEquivalentLayer::LayerType::INSCRN'), 'func0': ('EnergyPlus::WindowEquivalentLayer::RB_BEAM', 'EnergyPlus::WindowEquivalentLayer::IS_BEAM')}

literals differing: []

```cpp
bool RB_SWP(EnergyPlusData &state,
            CFSLAYER const &L, // RB layer
            CFSSWP &LSWP,      // returned: equivalent layer properties set
            const Real64 THETA // incident angle, 0 <= theta <= PI/2
)
{
    // FUNCTION INFORMATION:
    //       AUTHOR         ASHRAE 1311-RP
    //       DATE WRITTEN   unknown
    //       MODIFIED       Jason W. DeGraw 2023
    //       RE-ENGINEERED  na

    // PURPOSE OF THIS FUNCTION:
    //  Modifies roller blind shortwave properties. If not roller blind layer
    //  returns False.

    // FUNCTION ARGUMENT DEFINITIONS:
    //   sets ONLY RHOSFDD, RHOSBDD, TAUS_DD
    //  if missing, derive diffuse properties

    if (L.LTYPE != LayerType::ROLLB) {
        return false;
    }

    // normal beam-total properties of fabric
    Real64 RHOFF_BT0 = L.SWP_MAT.RHOSFBB + L.SWP_MAT.RHOSFBD; // front rho
    Real64 RHOBF_BT0 = L.SWP_MAT.RHOSBBB + L.SWP_MAT.RHOSBBD; // back rho

    Real64 TAUFF_BT0 = L.SWP_MAT.TAUSFBB + L.SWP_MAT.TAUSFBD; // front tau
    Real64 TAUBF_BT0 = L.SWP_MAT.TAUSBBB + L.SWP_MAT.TAUSBBD; // back tau

    RB_BEAM(state, THETA, RHOFF_BT0, TAUFF_BT0, L.SWP_MAT.TAUSFBB, LSWP.RHOSFBD, LSWP.TAUSFBB, LSWP.TAUSFBD);

    RB_BEAM(state, THETA, RHOBF_BT0, TAUBF_BT0, L.SWP_MAT.TAUSBBB, LSWP.RHOSBBD, LSWP.TAUSBBB, LSWP.TAUSBBD);

    return true;
}
```

```cpp
bool IS_SWP(EnergyPlusData &state,
            CFSLAYER const &L, // PD layer
            CFSSWP &LSWP,      // returned: equivalent layer properties set
            const Real64 THETA // incident angle, 0 <= theta <= PI/2
)
{
    // FUNCTION INFORMATION:
    //       AUTHOR         ASHRAE 1311-RP
    //       DATE WRITTEN   unknown
    //       MODIFIED       Jason W. DeGraw 2023
    //       RE-ENGINEERED  na

    // PURPOSE OF THIS FUNCTION:
    // Modifies Insect Screen shortwave properties. If not Insect Screen layer
    // returns False.

    // FUNCTION ARGUMENT DEFINITIONS:
    //   sets ONLY RHOSFDD, RHOSBDD, TAUS_DD
    //  if missing, derive diffuse properties

    if (L.LTYPE != LayerType::INSCRN) {
        return false;
    }

    // normal beam-total properties
    Real64 RHOFF_BT0 = L.SWP_MAT.RHOSFBB + L.SWP_MAT.RHOSFBD; // front rho
    Real64 RHOBF_BT0 = L.SWP_MAT.RHOSBBB + L.SWP_MAT.RHOSBBD; // back rho

    Real64 TAUFF_BT0 = L.SWP_MAT.TAUSFBB + L.SWP_MAT.TAUSFBD; // front tau
    Real64 TAUBF_BT0 = L.SWP_MAT.TAUSBBB + L.SWP_MAT.TAUSBBD; // back tau

    // front
    IS_BEAM(state, THETA, RHOFF_BT0, TAUFF_BT0, L.SWP_MAT.TAUSFBB, LSWP.RHOSFBD, LSWP.TAUSFBB, LSWP.TAUSFBD);

    // back -- call with reverse material properties
    IS_BEAM(state, THETA, RHOBF_BT0, TAUBF_BT0, L.SWP_MAT.TAUSBBB, LSWP.RHOSBBD, LSWP.TAUSBBB, LSWP.TAUSBBD);

    return true;
}
```

