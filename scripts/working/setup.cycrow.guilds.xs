#VERSION 17
#DESCRIPTION "Guilds: Setup script"

function main()
{
   $script.engine = script::engineVersion();

   $page.id = 9620;
   data::set("pageid.guilds", $page.id);
   text::load($page.id);

   $read.text = text::read($page.id, 99);
   clientSetModNameDisplay($read.text);

   $game.start.group = getGameStartGroupID();
   if ($game.start.group == 100)
      return null;


   if (scriptExists("plugin.manager.waretext"))
      START this->call("plugin.manager.waretext", $page.id);

   this->call("plugin.guilds.loadconfig", FALSE);
   $main.universe = this->call("plugin.guilds.utils", "mainUniverse", null, null);

   START this->call("plugin.guilds.donoto");

   $tasks = PLAYERSHIP->getAllRunningTasks();
   if ($tasks)
   {
      $i = array::size($tasks);
      while ($i)
      {
         dec($i);
         $t = $tasks[$i];
         if (PLAYERSHIP->isScriptOnStack("plugin.cargobeam.start", $t))
            PLAYERSHIP->startScriptTask("!lib.interrupt", $t, 1000, null, null, null, null, null);
      }
   }

// create guild data
   $version = getScriptVersion();
   $data = data::get("guilds.data");
   if not ($data)
   {
      $data = table::alloc();
      $data["version"] = $version;


// do one time init
      $sector = getSectorByCoord(22, 3);
      if ($sector->exists())
      {
         $flying.ware = SS_SH_K_M2;
         $main.type = ware::mainType($flying.ware);
         $sub.type = getSubtype($flying.ware);
         $flying.ware = createFlyingWare($main.type, $sub.type, 1, $sector, -21000, 7500, 40000, FALSE);
         $flying.ware->setFlyingWareBlueprint(TRUE);
         $flying.ware->setDiscovery(30000);
         $flying.ware->setInvincible(TRUE);
         wait(100);
         $flying.ware->player::setLFLTarget(TRUE, 200000);
      }

      data::set("guilds.data", $data);

// adjust pirate/yaki relations
      $array = getRaceShips(Pirates, OBJ_SHIP);
      gosub NeutralRelation;
      $array = getRaceShips(Yaki, OBJ_SHIP);
      gosub NeutralRelation;
      $array = getRaceStations(Pirates, OBJ_STATION);
      gosub NeutralRelation;
      $array = getRaceStations(Yaki, OBJ_STATION);
      gosub NeutralRelation;

      $table = table::alloc();
      $table[SS_WARE_SPECIAL_DISCOVERY] = 100;
      $table[SS_WARE_R245] = 20;
      $table[SS_WARE_GLOWINGCRYSTAL] = 20;
      $table[SS_WARE_BLACKCRYSTAL] = 50;
      $table[SS_WARE_TRANSPCRYSTAL] = 100;
      $table[SS_WARE_YELLOWCRYSTAL] = 250;
      $table[SS_WARE_GREENCRYSTAL] = 500;
      $table[SS_WARE_BLUECRYSTAL] = 1000;
      $table[SS_WARE_REDCRYSTAL] = 2500;
      $table[SS_WARE_QUANTUMPR] = 30;
      $table[SS_WARE_FOCUSCR] = 30;
      START this->call("plugin.guilds.addtoasteroid", $table, FALSE, TRUE);

      START this->call("plugin.guilds.sectors", null, "init", null, null);

      $engine = script::engineVersion();
      if ($engine <= 70)
      {
         $tmp = "asteroid";
         START this->call("plugin.guilds.patch", $tmp, 5000);
      }

// check if the data is an older version
   }
   else
   {
      $check.version = $data["version"];
      if ($version > $check.version)
      {
         $update.version = $check.version;
         while ($version > $update.version)
         {
            inc($update.version);
            this->call("plugin.guilds.patch", $update.version);
         }
         $data["version"] = $version;
      }
   }

   $guild.data = $data;
// Initilise the Guilds Data
   START this->call("plugin.guilds.init", $data);

// Setup Repair Drones
   upgradeAddCustomDrone(SS_WARE_REPAIRDRONE, SS_SH_REPAIR_DRONE, COMMAND_REPAIR_TARGET);
   addMilitaryDockType(SS_DOCK_PI_MILITARY);
   registerDroneCarrier(SS_SH_TR_LOST_M7D, SS_SH_TR_DRONE);

// Setup Races
   race::addFlags(Corporation2, RaceFlag::Inactive);
   race::addFlags(SpareRace2, RaceFlag::Inactive);
   race::addFlags(SpareRace1, RaceFlag::FixedNotority);
   race::addFlags(SpareRace1, RaceFlag::NPC);
   race::addFlags(SpareRace1, RaceFlag::Organised);
   race::addFlags(SpareRace1, RaceFlag::Piloted);
   race::addFlags(SpareRace1, RaceFlag::PilotSubrace);
   race::addFlags(SpareRace1, RaceFlag::HasEconomy);
   race::removeFlags(SpareRace1, 2097152);
   race::removeFlags(Beryll, 2097152);
   race::addFlags(Beryll, RaceFlag::NPC);
   race::removeFlags(Industritech, 2097152);
   race::addFlags(Industritech, RaceFlag::NPC);
   race::removeFlags(Corporation1, 2097152);
   race::removeFlags(Corporation1, RaceFlag::Inactive);
   race::addFlags(Corporation1, RaceFlag::HasEconomy);
   race::addFlags(Corporation1, RaceFlag::NPC);
   race::addFlags(Corporation1, RaceFlag::Organised);
   race::addFlags(Corporation1, RaceFlag::TerranGroup);
   $race = Corporation1;
   $race->corpSetConnectedRace(Terran);
   $race->corpSetSpeakerRace(Terran);
   setNotoriety(SpareRace1, PlayerRace, Notoriety::Max);
   setNotoriety(SpareRace1, Argon, Notoriety::Neutral);
   setNotoriety(Argon, SpareRace1, Notoriety::Neutral);
   setNotoriety(Corporation1, Terran, Notoriety::Max);
   setNotoriety(Terran, Corporation1, Notoriety::Max);

   race::setWelcomeID(SpareRace1, 17001);
   race::setVoiceTextID(SpareRace1, 115);
   race::setWelcomeID(Corporation1, 17002);
   race::setVoiceTextID(Corporation1, 129);
   race::setRankPage(Corporation1, 842);

// Setup luxury wares
   setWareFlags(SS_WARE_WINE, WareFlag::Luxury);
   setWareFlags(SS_WARE_GAMES, WareFlag::Luxury);
   setWareFlags(SS_WARE_MOTION, WareFlag::Luxury);
   setWareFlags(SS_WARE_PMETALS, WareFlag::Luxury);
   setWareFlags(SS_WARE_TOBACCO, WareFlag::Luxury);
   setWareFlags(SS_WARE_CLOTHES, WareFlag::Luxury);
   setWareFlags(SS_WARE_JEWELLERY, WareFlag::Luxury);
   setWareFlags(SS_WARE_PC, WareFlag::Luxury);
   setWareFlags(SS_WARE_SCULPTURE, WareFlag::Luxury);
   setWareFlags(SS_WARE_PAINTING, WareFlag::Luxury);
   setWareFlags(SS_WARE_TRANSLATE, WareFlag::Luxury);
   setWareFlags(SS_WARE_MEDIC, WareFlag::Luxury);
   setWareFlags(SS_WARE_SPORT, WareFlag::Luxury);
   setWareFlags(SS_WARE_HOLO, WareFlag::Luxury);
   setWareFlags(SS_WARE_LUXURYFOOD, WareFlag::Luxury);
   setWareFlags(SS_WARE_DRUGS, WareFlag::Luxury);

// set illegal wares
   $array = arrayCreateWithSize(2, SS_WARE_PRIESTPETAL, SS_WARE_DPACKAGE, null, null, null, null, null, null);
   $i = array::size($array);
   while ($i)
   {
      dec($i);
      $ware = $array[$i];
      setWareIllegal($ware, Argon, TRUE);
      setWareIllegal($ware, Boron, TRUE);
      setWareIllegal($ware, Split, TRUE);
      setWareIllegal($ware, Paranid, TRUE);
      setWareIllegal($ware, Teladi, TRUE);
      setWareIllegal($ware, Terran, TRUE);
      setWareIllegal($ware, Corporation1, TRUE);
      setWareIllegal($ware, OTAS, TRUE);
      setWareIllegal($ware, Atreus, TRUE);
      setWareIllegal($ware, NMMC, TRUE);
      setWareIllegal($ware, TerraCorp, TRUE);
      setWareIllegal($ware, Goner, TRUE);
      setWareIllegal($ware, Industritech, TRUE);
   }

// setup equipment
   $wareflags = WareFlag::Once | WareFlag::Equipment;
   setWareFlags(SS_WARE_BOUNTYTRACK, $wareflags);
   setWareFlags(SS_WARE_BOARDING_TELE, $wareflags);
   setWareFlags(SS_WARE_MINERAL_ENH, $wareflags);
   setWareFlags(SS_WARE_ADVJUMP_ACCEL, $wareflags);
   setWareFlags(SS_WARE_ADVJUMP_FTL, $wareflags);
   setWareFlags(SS_WARE_SHIELDBOOST, $wareflags);
   $wareflags = WareFlag::Once | WareFlag::Equipment | WareFlag::NoPrice;
   setWareFlags(SS_WARE_SECRETSCANNER, $wareflags);
   $wareflags = WareFlag::Once | WareFlag::Equipment | WareFlag::Software;
   setWareFlags(SS_WARE_CY_SCS, $wareflags);
   setWareFlags(SS_WARE_DOCKING_EXT, $wareflags);
   setWareFlags(SS_WARE_SW_TRADEEXT_2, $wareflags);
   setWareFlags(SS_WARE_SW_TRADEEXT_3, $wareflags);
   setWareFlags(SS_WARE_MERCNET, $wareflags);
   setWareFlags(SS_WARE_SECRETSCANNER, $wareflags);
   $wareflags = WareFlag::Once | WareFlag::Equipment | WareFlag::EquipmentVolume;
   setWareFlags(SS_WARE_ESCAPECAP, $wareflags);
   setWareFlags(SS_WARE_AUTOEJECT, $wareflags);
   setWareFlags(SS_WARE_CAPT_CABIN, $wareflags);
   setWareFlags(SS_WARE_CY_CARGOBEAM, $wareflags);
   setWareFlags(SS_WARE_ADVJUMP_SOLAR, $wareflags);
   setWareFlags(SS_WARE_ADVJUMP, $wareflags);
   setWareFlags(SS_WARE_JD_ENERGY, $wareflags);
   $wareflags = WareFlag::Equipment | WareFlag::EquipmentVolume;
   setWareFlags(SS_WARE_CABIN_S, $wareflags);
   setWareFlags(SS_WARE_CABIN_XL, $wareflags);
   setWareFlags(SS_WARE_CABIN_F, $wareflags);
   setWareFlags(SS_WARE_CABIN_L, $wareflags);
   setWareFlags(SS_WARE_CABIN_M, $wareflags);
   $wareflags = WareFlag::Equipment | WareFlag::EquipmentVolume | WareFlag::Dummy | WareFlag::NoEject | WareFlag::NoPrice | WareFlag::Permanant;
   setWareFlags(SS_WARE_CABIN_S_O, $wareflags);
   setWareFlags(SS_WARE_CABIN_XL_O, $wareflags);
   setWareFlags(SS_WARE_CABIN_M_O, $wareflags);
   setWareFlags(SS_WARE_CABIN_L_O, $wareflags);
   setWareFlags(SS_WARE_CABIN_F_O, $wareflags);
   $wareflags = WareFlag::Equipment | WareFlag::Once | WareFlag::NoEject | WareFlag::NoPrice | WareFlag::Permanant;
   setWareFlags(SS_WARE_OVERTUNE, $wareflags);
   setWareFlags(SS_WARE_OVERTUNE_IA, $wareflags);
   setWareFlags(SS_WARE_OVERTUNE_POOR, $wareflags);
   $wareflags = WareFlag::EquipmentPack | WareFlag::EquipmentVolume | WareFlag::Equipment;
   setWareFlags(SS_WARE_PACK_PIRACY, $wareflags);
   setWareFlags(SS_WARE_PACK_COMBAT, $wareflags);
   setWareFlags(SS_WARE_PACK_GENERAL, $wareflags);
   setWareFlags(SS_WARE_PACK_MINING, $wareflags);
   setWareFlags(SS_WARE_PACK_TRADE, $wareflags);
   setWareFlags(SS_WARE_ADVJUMP_KIT, $wareflags);
   $wareflags = WareFlag::Player | WareFlag::Once | WareFlag::Equipment;
   setWareFlags(SS_WARE_L_BOUNTY, $wareflags);
   setWareFlags(SS_WARE_LFL_UPGRADE, $wareflags);
   setWareFlags(SS_WARE_WORMHOLE_TRACK, $wareflags);
   $wareflags = WareFlag::Permanant | WareFlag::Dummy | WareFlag::NoPrice | WareFlag::NoEject | WareFlag::Fluff;
   setWareFlags(SS_WARE_DPACKAGE, $wareflags);
   setWareFlags(SS_WARE_CRYSTALLINE, $wareflags);


   $table = table::alloc();
   $table[SS_WARE_SW_PIRACY] = 1;
   $table[SS_WARE_CY_SCS] = 1;
   $table[SS_WARE_TECH276] = 1;
   $table[SS_WARE_CY_CARGOBEAM] = 1;
   addEquipmentPack(SS_WARE_PACK_PIRACY, $table);
   $table = table::alloc();
   $table[SS_WARE_SW_FIGHT_1] = 1;
   $table[SS_WARE_SW_FIGHT_2] = 1;
   $table[SS_WARE_MISSILEDEF] = 1;
   addEquipmentPack(SS_WARE_PACK_COMBAT, $table);
   $table = table::alloc();
   $table[SS_WARE_TECH231] = 1;
   $table[SS_WARE_SCANNER2] = 1;
   $table[SS_WARE_SW_NAV_1] = 1;
   $table[SS_WARE_SW_SPECIAL_1] = 1;
   $table[SS_WARE_BOOST] = 1;
   addEquipmentPack(SS_WARE_PACK_GENERAL, $table);
   $table = table::alloc();
   $table[SS_WARE_SW_MINE] = 1;
   $table[SS_WARE_TECH275] = 1;
   $table[SS_WARE_SW_SPECIAL_1] = 1;
   $table[SS_WARE_ORECOLLECTOR] = 1;
   addEquipmentPack(SS_WARE_PACK_MINING, $table);
   $table = table::alloc();
   $table[SS_WARE_TECH277] = 1;
   $table[SS_WARE_SW_TRADE_1] = 1;
   $table[SS_WARE_SW_TRADE_2] = 1;
   $table[SS_WARE_SW_TRADEEXT_2] = 1;
   $table[SS_WARE_BESTBUY] = 1;
   $table[SS_WARE_BESTSELL] = 1;
   addEquipmentPack(SS_WARE_PACK_TRADE, $table);
   $table = table::alloc();
   $table[SS_WARE_ADVJUMP] = 1;
   $table[SS_WARE_ADVJUMP_ACCEL] = 1;
   $table[SS_WARE_SW_NAV_1] = 1;
   addEquipmentPack(SS_WARE_ADVJUMP_KIT, $table);

   wareSetInstallScript(SS_WARE_DOCKING_EXT, "plugin.guilds.dockingext", 20001);
   wareSetInstallScript(SS_WARE_OVERTUNE, "plugin.guilds.overtune", 20002);
   wareSetInstallScript(SS_WARE_ADVJUMP_SOLAR, "plugin.advjump.solar", 20003);
   wareSetInstallScript(SS_WARE_SHIELDBOOST, "plugin.guilds.shieldboost.check", 20004);

   wareAddDeployScript(SS_WARE_OWP_SMALL, "plugin.owp.deploy");
   wareAddDeployScript(SS_WARE_OWP_MEDIUM, "plugin.owp.deploy");
   wareAddDeployScript(SS_WARE_OWP_LARGE, "plugin.owp.deploy");

   upgradeAddCustom(SS_WARE_SPYSAT, SS_SH_SPYSAT);


// setup weapons
   laser::addRestriction(SS_LASER_KH_ALPHA, Khaak);
   laser::addRestriction(SS_LASER_KH_BETA, Khaak);
   laser::addRestriction(SS_LASER_KH_GAMMA, Khaak);
   laser::addRestriction(SS_LASER_EMPE, ATF);
   laser::addRestriction(SS_LASER_EMPE, Darkspace);
   laser::addRestriction(SS_LASER_EMPE, Terran);
   laser::addRestriction(SS_LASER_EMPE, Corporation1);
   laser::addRestriction(SS_LASER_EMPE, Xenon);
   laser::addRestriction(SS_LASER_TR_PC, ATF);
   laser::addRestriction(SS_LASER_TR_PC, Terran);
   laser::addRestriction(SS_LASER_TR_PC, Corporation1);
   laser::addRestriction(SS_LASER_TR_PC, Darkspace);
   laser::addRestriction(SS_LASER_TR_PC, SpareRace1);
   laser::addRestriction(SS_LASER_FUSIONBEAM, ATF);
   laser::addRestriction(SS_LASER_FUSIONBEAM, Terran);
   laser::addRestriction(SS_LASER_FUSIONBEAM, Corporation1);
   laser::addRestriction(SS_LASER_FUSIONBEAM, Darkspace);
   laser::addRestriction(SS_LASER_FUSIONBEAM, StrongArms);
   laser::addRestriction(SS_LASER_PBC, Argon);
   laser::addRestriction(SS_LASER_PBC, Boron);
   laser::addRestriction(SS_LASER_PBC, Pirates);
   laser::addRestriction(SS_LASER_PBC, UnknownRace);
   laser::addRestriction(SS_LASER_PBC, FriendRace);
   laser::addRestriction(SS_LASER_PBC, Goner);
   laser::addRestriction(SS_LASER_PBC, OTAS);
   laser::addRestriction(SS_LASER_PBC, TerraCorp);
   laser::addRestriction(SS_LASER_PBC, Atreus);
   laser::addRestriction(SS_LASER_PBC, StrongArms);
   laser::addRestriction(SS_LASER_PBC, Dukes);
   laser::addRestriction(SS_LASER_TRIBEAM, Paranid);
   laser::addRestriction(SS_LASER_TRIBEAM, Beryll);
   laser::addRestriction(SS_LASER_TRIBEAM, Yaki);
   laser::addRestriction(SS_LASER_TRIBEAM, Industritech);
   laser::addRestriction(SS_LASER_TRIBEAM, Xenon);
   laser::addRestriction(SS_LASER_TRIBEAM, StrongArms);
   laser::addRestriction(SS_LASER_PAL, StrongArms);
   laser::addRestriction(SS_LASER_PAL, Split);
   laser::addRestriction(SS_LASER_PAL, UnknownRace);
   laser::addRestriction(SS_LASER_PAL, Xenon);
   laser::addRestriction(SS_LASER_PAL, Teladi);
   laser::addRestriction(SS_LASER_PAL, NMMC);
   laser::addRestriction(SS_LASER_PAL, SpareRace1);
   laser::addRestriction(SS_LASER_EMRG, Corporation1);
   laser::addRestriction(SS_LASER_EMRG, Terran);
   laser::addRestriction(SS_LASER_EMRG, ATF);
   laser::addRestriction(SS_LASER_EMRG, Darkspace);
   laser::addRestriction(SS_LASER_IRE, Darkspace);
   laser::addRestriction(SS_LASER_IRE, Xenon);
   laser::addRestriction(SS_LASER_IRE, Argon);
   laser::addRestriction(SS_LASER_IRE, Boron);
   laser::addRestriction(SS_LASER_IRE, Split);
   laser::addRestriction(SS_LASER_IRE, Paranid);
   laser::addRestriction(SS_LASER_IRE, Teladi);
   laser::addRestriction(SS_LASER_IRE, Pirates);
   laser::addRestriction(SS_LASER_IRE, Goner);
   laser::addRestriction(SS_LASER_IRE, PlayerRace);
   laser::addRestriction(SS_LASER_IRE, FriendRace);
   laser::addRestriction(SS_LASER_IRE, UnknownRace);
   laser::addRestriction(SS_LASER_IRE, SpareRace1);
   laser::addRestriction(SS_LASER_IRE, SpareRace2);
   laser::addRestriction(SS_LASER_IRE, Yaki);
   laser::addRestriction(SS_LASER_IRE, OTAS);
   laser::addRestriction(SS_LASER_IRE, TerraCorp);
   laser::addRestriction(SS_LASER_IRE, Atreus);
   laser::addRestriction(SS_LASER_IRE, NMMC);
   laser::addRestriction(SS_LASER_IRE, StrongArms);
   laser::addRestriction(SS_LASER_IRE, Beryll);
   laser::addRestriction(SS_LASER_IRE, Dukes);
   laser::addRestriction(SS_LASER_IRE, Industritech);
   laser::addRestriction(SS_LASER_IRE, Corporation1);
   laser::addRestriction(SS_LASER_IRE, Corporation2);
   laser::addRestriction(SS_LASER_GPE, Xenon);
   laser::addRestriction(SS_LASER_GPE, Beryll);
   laser::addRestriction(SS_LASER_FUBL, Teladi);
   laser::addRestriction(SS_LASER_FUBL, Pirates);
   laser::addRestriction(SS_LASER_HEPR, Xenon);
   laser::addRestriction(SS_LASER_PPG, Paranid);
   laser::addRestriction(SS_LASER_PPG, Industritech);
   laser::addRestriction(SS_LASER_PPG, Beryll);
   laser::addRestriction(SS_LASER_EMDA, Beryll);
   laser::addRestriction(SS_LASER_EMDA, Paranid);
   laser::addRestriction(SS_LASER_EMDA, Yaki);
   laser::addRestriction(SS_LASER_DMBC, Xenon);
   laser::addRestriction(SS_LASER_IONC, Boron);
   laser::addRestriction(SS_LASER_IONC, OTAS);
   laser::addRestriction(SS_LASER_IONC, Argon);
   laser::addRestriction(SS_LASER_IONC, Atreus);
   laser::addRestriction(SS_LASER_PBP, StrongArms);
   laser::addRestriction(SS_LASER_PBP, Split);
   laser::addRestriction(SS_LASER_PBP, SpareRace1);
   laser::addRestriction(SS_LASER_QSC, Xenon);
   laser::addRestriction(SS_LASER_PRG, Argon);
   laser::addRestriction(SS_LASER_PRG, Boron);
   laser::addRestriction(SS_LASER_PRG, Atreus);
   laser::addRestriction(SS_LASER_PRG, SpareRace1);
   laser::addRestriction(SS_LASER_PRG, OTAS);
   laser::addRestriction(SS_LASER_PRG, TerraCorp);
   laser::addRestriction(SS_LASER_PBE, Split);
   laser::addRestriction(SS_LASER_PBE, StrongArms);
   laser::addRestriction(SS_LASER_PBE, Yaki);
   laser::addRestriction(SS_LASER_EMP, Terran);
   laser::addRestriction(SS_LASER_EMP, Corporation1);
   laser::addRestriction(SS_LASER_EMP, TerraCorp);
   laser::addRestriction(SS_LASER_EMP, ATF);
   laser::addRestriction(SS_LASER_EMP, Darkspace);
   laser::addRestriction(SS_LASER_EMP, Xenon);
   laser::addRestriction(SS_LASER_FBL, Paranid);
   laser::addRestriction(SS_LASER_FBL, Industritech);
   laser::addRestriction(SS_LASER_FBL, Beryll);
   laser::addRestriction(SS_LASER_FBL, Yaki);
   laser::addRestriction(SS_LASER_PD, Pirates);
   laser::addRestriction(SS_LASER_PD, Dukes);
   laser::addRestriction(SS_LASER_EBC, Teladi);
   laser::addRestriction(SS_LASER_EBC, NMMC);
   laser::addRestriction(SS_LASER_EBC, Pirates);
   laser::addRestriction(SS_LASER_EBC, SpareRace1);

   shipType::setMakerRace(SS_SH_CN_STARGAZER, Boron);
   shipType::setMakerRace(SS_SH_CN_TP, Boron);
   shipType::setMakerRace(SS_SH_MERC_M1, Pirates);
   shipType::setMakerRace(SS_SH_MERC_M2, Pirates);
   shipType::setMakerRace(SS_SH_MERC_M7, Pirates);
   shipType::setMakerRace(SS_SH_MERC_M6, Pirates);
   shipType::setMakerRace(SS_SH_MERC_M8, Pirates);
   shipType::setMakerRace(SS_SH_MERC_M3, Pirates);
   shipType::setMakerRace(SS_SH_MERC_M3P, Pirates);
   shipType::setMakerRace(SS_SH_MERC_M4, Pirates);
   shipType::setMakerRace(SS_SH_MERC_M5, Pirates);
   shipType::setMakerRace(SS_SH_BH_M4, Split);
   shipType::setMakerRace(SS_SH_BH_M3, Argon);
   shipType::setMakerRace(SS_SH_AG_M4, Xenon);
   shipType::setMakerRace(SS_SH_AG_M6, Xenon);
   shipType::setMakerRace(SS_SH_AG_M1, Xenon);
   shipType::setMakerRace(SS_SH_AG_M3, Xenon);
   shipType::setSecondaryMakerRace(SS_SH_S_M3_ADV, Paranid);
   shipType::setSecondaryMakerRace(SS_SH_CN_STARGAZER, Terran);
   shipType::setSecondaryMakerRace(SS_SH_CN_TP, Paranid);
   shipType::setSecondaryMakerRace(SS_SH_MERC_M1, Split);
   shipType::setSecondaryMakerRace(SS_SH_MERC_M2, Split);
   shipType::setSecondaryMakerRace(SS_SH_MERC_M7, Split);
   shipType::setSecondaryMakerRace(SS_SH_MERC_M6, Split);
   shipType::setSecondaryMakerRace(SS_SH_MERC_M8, Split);
   shipType::setSecondaryMakerRace(SS_SH_MERC_M3, Split);
   shipType::setSecondaryMakerRace(SS_SH_MERC_M3P, Split);
   shipType::setSecondaryMakerRace(SS_SH_MERC_M4, Split);
   shipType::setSecondaryMakerRace(SS_SH_MERC_M5, Split);
   shipType::setSecondaryMakerRace(SS_SH_A_HYBRID, Terran);
   shipType::setSecondaryMakerRace(SS_SH_PI_M3, Terran);
   shipType::setSecondaryMakerRace(SS_SH_SA_M3, Terran);
   shipType::setSecondaryMakerRace(SS_SH_SA_M3P, Terran);
   shipType::setSecondaryMakerRace(SS_SH_FLAGSHIP, Argon);
   shipType::setSecondaryMakerRace(SS_SH_A_M2P, Terran);
   shipType::setSecondaryMakerRace(SS_SH_AG_M4, Split);
   shipType::setSecondaryMakerRace(SS_SH_AG_M3, Argon);
   shipType::setSecondaryMakerRace(SS_SH_AG_M6, Paranid);
   shipType::setSecondaryMakerRace(SS_SH_AG_M1, Paranid);
   shipType::setSecondaryMakerRace(SS_SH_AG_M1, Teladi);

// adjust sectors
   $sector = getSectorByCoord(0, 15);
   if ($sector->exists())
   {
      $sector.owner = $sector->getOwner();
      if ($sector.owner == Boron)
      {
         $sector->setOwner(FriendRace);
         $read.text = text::read($page.id, 304);
         $sector->setOverrideRaceName($read.text);
         $table = $sector->getStationsTable();
         if ($table)
         {
            $key = tableNext($table, null);
            while ($key)
            {
               $key->setOwner(FriendRace);
               $key = tableNext($table, $key);
            }
         }
      }
   }

// add achivements
   achievement::register("bounty.guild.1", $page.id, 1182, TRUE);
   achievement::register("bounty.guild.2", $page.id, 1184, TRUE);
   achievement::register("beryll.plot.1", $page.id, 1000140, TRUE);
   achievement::register("assassin.guild.1", $page.id, 400039, TRUE);
   achievement::register("beryll.plot.cadet", $page.id, 1000177, TRUE);
   achievement::register("beryll.plot.2", $page.id, 1000179, TRUE);
   achievement::register("beryll.plot.3", $page.id, 1000181, TRUE);
   achievement::register("beryll.plot.4", $page.id, 1000183, TRUE);
   achievement::register("beryll.plot.5", $page.id, 1000185, TRUE);
   achievement::register("lost.colony", $page.id, 1100017, TRUE);

// add black market weapons
   if ($script.engine >= 73)
   {
      barter::addBlackWare(SS_LASER_KH_ALPHA, 2);
      barter::addBlackWare(SS_LASER_KH_BETA, 2);
      barter::addBlackWare(SS_LASER_KH_GAMMA, 1);
      barter::addBlackWare(SS_MISSILE_2, 5);
      barter::addBlackWare(SS_MISSILE_1, 5);
      barter::addBlackWare(SS_MISSILE_3, 5);
      barter::addBlackWare(SS_LASER_DMBC, 3);
      barter::addBlackWare(SS_LASER_GPE, 10);
      barter::addBlackWare(SS_LASER_QSC, 2);
      barter::addBlackWare(SS_WARE_ADVJUMP, 10);
      barter::addBlackWare(SS_WARE_BOARDING_TELE, 5);
      barter::addBlackWare(SS_WARE_CY_CARGOBEAM, 5);
      barter::addBlackWare(SS_WARE_ADVJUMP_ACCEL, 2);
      barter::addBlackWare(SS_WARE_DOCKING_EXT, 20);
      barter::addBlackWare(SS_WARE_AUTOEJECT, 10);
      barter::addBlackWare(SS_WARE_MINERAL_ENH, 4);
      barter::addBlackWare(SS_WARE_ESCAPECAP, 5);
      barter::addBlackWare(SS_LASER_HEPR, 5);
   }

// add bbs articles
   START this->call("plugin.bbs.init", $data);

// Start background tasks
   START this->call("plugin.planets.run", FALSE);
   START this->call("plugin.guilds.run", FALSE);
   START this->call("plugin.bbs.run");
   START this->call("plugin.logistics.run");

// Add Hotkeys
   $key.id = registerMenuHotkey("plugin.boarding.tele", InputType::Upgrades, $page.id, 3000, TRUE, null);
   $key.id = registerMenuHotkey("plugin.scs.claim", InputType::Upgrades, $page.id, 3081, TRUE, null);
   $key.id = registerEventHotkey("plugin.cargobeam.hotkey", InputType::Upgrades, $page.id, 3030, null);
   $key.id = registerMenuHotkey("plugin.advjump.hotkey", InputType::Menus, 7539, 37, TRUE, null);
   $key.id = registerMenuHotkey("plugin.advjump.hotkey.target", InputType::Menus, 7539, 38, TRUE, null);
   $key.id = registerMenuHotkey("plugin.guilds.hotkey.overtune", InputType::Upgrades, $page.id, 4030, TRUE, null);
   $key.id = registerMenuHotkey("plugin.tradesys.wsearch.hotkey", InputType::Freight, 9616, 1, TRUE, null);
   $key.id = registerMenuHotkey("plugin.guilds.shieldboost.hotkey", InputType::Upgrades, $page.id, 4190, TRUE, null);
   $key.logistics = registerMenuHotkey("plugin.logistics.menu", InputType::Menus, $page.id, 4200, TRUE, null);
   $data["key.logistics"] = $key.logistics;

   $input.context = table::alloc();
   $data["input.context"] = $input.context;
   $arr = arrayCreateWithSize(2, Hotkey::SectorMap, 537, null, null, null, null, null, null);
   $context = input::addContext("guilds.main", InputContext::Trade, $arr);
   $input.context["guilds.main"] = $context;

   $engine = script::engineVersion();
   if ($engine >= 72)
   {
      sidebarAddPersonalExt("weapon.browser", 63, $page.id, 3300, Sidebar::Empire, "plugin.guilds.wbrowser.menu");
      sidebarAddPersonalExt("cycrow.roverview", 122, $page.id, 3070, Sidebar::Empire, "plugin.roverview.menu");
      sidebarAddPersonalExt("guilds.masscc", 40, $page.id, 4100, Sidebar::Empire, "plugin.guilds.masscc.menu");
   }
   else
   {
      sidebarAddPersonal("weapon.browser", 63, $page.id, 3300, "plugin.guilds.wbrowser.menu");
      sidebarAddPersonal("cycrow.roverview", 122, $page.id, 3070, "plugin.roverview.menu");
      sidebarAddPersonal("guilds.masscc", 40, $page.id, 4100, "plugin.guilds.masscc.menu");
   }
   sidebarAddPersonal("guilds.config", 65, $page.id, 109, "plugin.guilds.configmenu");
   sidebarAddPersonal("loadout.manager", 153, $page.id, 3031, "plugin.loadoutm.mainmenu");
   sidebarAddNavigation("guilds.soverview", 78, $page.id, 3400, "plugin.guilds.soverview.menu");
   sidebarAddNavigation("adv.jump", 30, 2010, 226, "plugin.advjump.menu.event");
   sidebarAddNavigation("ware.search", 7, 9616, 1, "plugin.tradesys.wsearch.hotkey");
   sidebarAddPersonal("logistics", 17, $page.id, 4200, "plugin.logistics.menu");

// Add menus to context menus
   objContextAdd("planet.econ", OBJ_DOCK, 59, $page.id, 1, "plugin.planets.info");
   objContextAdd("guild.board", OBJ_DOCK, 40, $page.id, 100, "plugin.guilds.menu");
   objContextAdd("guild.board.ship", OBJ_SHIP, 40, $page.id, 100, "plugin.guilds.menu");
   objContextAdd("bbs", OBJ_DOCK, 4, $page.id, 123, "plugin.bbs.menu");
   objContextAdd("guilds.cabin", OBJ_SHIP, 22, $page.id, 137, "plugin.guilds.cabinmenu");
   objContextAdd("guilds.capt", OBJ_STATION, 42, $page.id, 138, "plugin.guilds.relax");
   objContextAdd("guilds.wakeup", OBJ_STATION, 55, $page.id, 140, "plugin.guilds.relax");
   objContextAdd("guilds.deepscan", OBJ_ASTEROID, 68, $page.id, 141, "plugin.guilds.deepscan.menu");
   objContextAdd("cy.scs", OBJ_SHIP, 12, $page.id, 3086, "plugin.scs.objcontext");
   objContextAdd("guild.cargohack", OBJ_SHIP_MOVEABLE, 23, $page.id, 151, "plugin.guilds.equipmentcontext");
   objContextAdd("guild.overtune.on", OBJ_SHIP_MOVEABLE, 118, $page.id, 4031, "plugin.guilds.equipmentcontext");
   objContextAdd("guild.overtune.off", OBJ_SHIP_MOVEABLE, 119, $page.id, 4032, "plugin.guilds.equipmentcontext");

   commSetGlobal(OBJ_DOCK, null, "plugin.guilds.comm", TRUE);
   commSetGlobal(OBJ_SHIP, null, "plugin.guilds.comm", TRUE);

   addCustomCommand(9615, CmdMenu.Special);
   addCustomCommand(9616, CmdMenu.Special);
   addCustomCommand(9617, CmdMenu.Special);
   addCustomCommand(9618, CmdMenu.Special);
   addCustomCommand(9619, CmdMenu.Special);
   addCustomCommand(9620, CmdMenu.Special);

   commands::removeGlobal(COMMAND_ADVJUMP_AUTO, OBJ_SHIP, PlayerRace);

   commands::setGlobal(COMMAND_CYCROW_CLAIM, "plugin.scs.cmd", 50, OBJ_SHIP_MOVEABLE, null);
   commands::setGlobal(COMMAND_SHOPPING_LIST, "plugin.shopping.cmd", 50, OBJ_SHIP_MOVEABLE, null);
   commands::setGlobal(SHIPCOMMAND_9616, "plugin.tradesys.cmd.wsearch.pl", 50, OBJ_SHIP, PlayerRace);
   commands::setGlobal(SHIPCOMMAND_9617, "plugin.tradesys.cmd.lanalyse.pl", 50, OBJ_SHIP, PlayerRace);
   commands::setGlobal(COMMAND_CYCROW_JUMP, "plugin.advjump.cmd.jump", 10, OBJ_SHIP_MOVEABLE, null);
   commands::setGlobal(COMMAND_ADVJUMP_AUTO, "plugin.advjump.autojump", 10, OBJ_SHIP_MOVEABLE, PlayerRace);
   commands::setGlobal(COMMAND_SHIP_DOCKTENDER, "plugin.guilds.docktend.std", 50, OBJ_SHIP_MOVEABLE, null);
   commands::setGlobal(COMMAND_SHIP_TRADEROUTE, "plugin.tradesys.cmd.route.pl", 50, OBJ_SHIP, null);
   commands::removeGlobal(COMMAND_LOGISTICS_NETWORK, OBJ_SHIP, null);

   setShipCommandMenu(COMMAND_CYCROW_CLAIM, "plugin.scs.cmd.menu", TRUE);
   setShipCommandMenu(COMMAND_SHOPPING_LIST, "plugin.shopping.cmd.menu", TRUE);
   setShipCommandMenu(SHIPCOMMAND_9616, "plugin.tradesys.cmd.wsearch.menu", TRUE);
   setShipCommandMenu(SHIPCOMMAND_9617, "plugin.tradesys.cmd.lanalyse.men", TRUE);
   setShipCommandMenu(COMMAND_CYCROW_JUMP, "plugin.advjump.menu.event", TRUE);
   setShipCommandMenu(COMMAND_SHIP_DOCKTENDER, "plugin.guilds.cmd.docktend.menu", TRUE);
   setShipCommandMenu(COMMAND_SHIP_TRADEROUTE, "plugin.tradesys.cmd.route.menu", TRUE);

   commands::setUpgrade(COMMAND_CYCROW_CLAIM, SS_WARE_CY_SCS, "plugin.scs.cmd.check");
   setCommandUpgrade(COMMAND_SHOPPING_LIST, TRUE);
   cmdAddAdditionalUpgrade(COMMAND_SHOPPING_LIST, SS_WARE_SW_TRADE_2);
   cmdAddAdditionalUpgrade(COMMAND_SHOPPING_LIST, SS_WARE_SW_NAV_1);
   setCommandUpgrade(SHIPCOMMAND_9616, TRUE);
   cmdAddAdditionalUpgrade(SHIPCOMMAND_9616, SS_WARE_SW_TRADEEXT_2);
   setCommandUpgrade(SHIPCOMMAND_9617, TRUE);
   cmdAddAdditionalUpgrade(SHIPCOMMAND_9617, SS_WARE_SW_TRADEEXT_3);
   setCommandUpgrade(COMMAND_CYCROW_JUMP, SS_WARE_SW_NAV_1);
   setCommandUpgrade(COMMAND_ADVJUMP_AUTO, SS_WARE_ADVJUMP);
   setCommandUpgrade(COMMAND_SHIP_DOCKTENDER, TRUE);
   cmdAddAdditionalUpgrade(COMMAND_SHIP_DOCKTENDER, SS_WARE_TECH277);
   cmdAddAdditionalUpgrade(COMMAND_SHIP_DOCKTENDER, SS_WARE_SW_TRADE_1);
   cmdAddAdditionalUpgrade(COMMAND_SHIP_DOCKTENDER, SS_WARE_SW_TRADE_2);
   cmdAddRequirement(COMMAND_SHIP_DOCKTENDER, "dock.tend.1", $page.id, 4000);
   setCommandUpgrade(COMMAND_SHIP_TRADEROUTE, TRUE);
   cmdAddAdditionalUpgrade(COMMAND_SHIP_TRADEROUTE, SS_WARE_SW_TRADEEXT_3);

   addGlobalSecondarySignal(SIGNAL_CREATED, null, OBJ_FACTORY, "plugin.guilds.signal.facbuild", 20, "guild.fac.build");
   addGlobalSecondarySignal(SIGNAL_KILLED, null, OBJ_SHIP, "plugin.guilds.signal.kill", 100, "guild.ship.kill");
   addGlobalSecondarySignal(SIGNAL_KILLED, null, OBJ_STATION, "plugin.guilds.signal.kill", 100, "guild.station.kill");
   addGlobalSecondarySignal(SIGNAL_CHANGESECTOR, null, OBJ_SHIP, "plugin.guilds.signal.chsec", 100, "guild.chsec");
   addGlobalSecondarySignal(SIGNAL_CREATED, null, OBJ_STATION, "plugin.guilds.signal.created", 90, "guilds.station.create");
   addGlobalSecondarySignal(SIGNAL_CREATED, null, OBJ_SHIP, "plugin.guilds.signal.created", 90, "guilds.ship.create");

   setWingCommandMenu(COMMAND_CYCROW_WING_JUMP, "plugin.advjump.menu.event", TRUE);

   wingSetCommandUpgrade(COMMAND_CYCROW_WING_JUMP, SS_WARE_SW_NAV_1);

   setWingGlobalCommandScript(COMMAND_CYCROW_WING_JUMP, PlayerRace, "plugin.advjump.cmd.wing", 50);

   addScriptOptions("plugin.guilds.config.start", $page.id, 109);

   god::registerEvent("plugin.guilds.god.event", 100);
   input::registerInfoScript("advjump.solar", OBJ_SHIP, "plugin.advjump.shipinfo");

   diplomacy::setCultureBonus(SpareRace1, 20, $page.id, 92000);
   if not (diplomacy::getInfluence(PlayerRace, SpareRace1))
      diplomacy::setInfluence(PlayerRace, SpareRace1, 0);

   $table = $guild.data["diplomacy.cmd"];
   if not ($table)
   {
      $table = table::alloc();
      $guild.data["diplomacy.cmd"] = $table;
   }

   if not ($table["claim.sector"])
   {
      $id = setAgentCustomCommandMenu("plugin.guilds.dipl.claimsector.c", $page.id, 91000, "plugin.guilds.dipl.claimsector", TRUE, 2);
      START this->call("plugin.guilds.delayevent", "guilds.diplomacy.claimsector", PLAYERSHIP, $id, null, 10000);
      $table["claim.sector"] = $id;
   }
   if not ($table["examine.sector"])
   {
      $id = setAgentCustomCommandMenu("plugin.guilds.dipl.examinesec", $page.id, 91003, "plugin.guilds.dipl.examinesec.m", TRUE, 1);
      START this->call("plugin.guilds.delayevent", "guilds.diplomacy.examinesector", PLAYERSHIP, $id, null, 10000);
      $table["examine.sector"] = $id;
   }
   if not ($table["drop.claim"])
   {
      $id = setAgentCustomCommandMenu("plugin.guilds.dipl.dropclaim", $page.id, 91006, "plugin.guilds.dipl.dropclaim.m", TRUE, 5);
      $table["drop.claim"] = $id;
   }
   if not ($table["support.claim"])
   {
      $id = setAgentCustomCommandMenu("plugin.guilds.dipl.claimsup", $page.id, 91009, "plugin.guilds.dipl.claimsup.m", TRUE, 3);
      $table["support.claim"] = $id;
   }

// Casino Games
   $page.id = 9611;
   text::load($page.id);
   data::set("cycrow.casino.pageid", $page.id);
   commSetGlobal(OBJ_SHIP, null, "plugin.casino.comm", TRUE);
// Boarding
   $page.id = 9604;
   data::set("pageid.boarding", $page.id);
// Trade Sys
   $page.id = 9616;
   text::load($page.id);
   data::set("pageid.tradesys", $page.id);
// Advanced Jumpdrive
   $page.id = 7539;
   data::set("advjump.pageid", $page.id);

// =====================
   return null;
}

sub NeutralRelation()
{
   if ($array)
   {
      $i = array::size($array);
      while ($i)
      {
         dec($i);
         $obj = $array[$i];
         if ($obj->exists())
         {
            if (PLAYERSHIP->exists())
               $obj->setRelation(PLAYERSHIP, Relation.Neutral);
            $obj->setRelation(PlayerRace, Relation.Neutral);
         }
      }
   }
}

