#VERSION 17
#DESCRIPTION "Guilds: Setup script"

#define DOWAREFLAGS(_ware, _wares, _flags)      foreach(_ware, _wares)  \
                                             { \
                                                setWareFlags(_ware, _flags); \
                                             }

function main()
{
   $script.engine = script::engineVersion();

   $page.id = 9620;
   data::set("pageid.guilds", $page.id);
   text::load($page.id);

   $read.text = text::read($page.id, 99);
   client::setModName($read.text);

   $game.start.group = getGameStartGroupID();
   if ($game.start.group == 100)
      return null;

   if (script::exists("plugin.manager.waretext"))
      START this->call("plugin.manager.waretext", $page.id);

   this->call("plugin.guilds.loadconfig", FALSE);
   this->call("plugin.guilds.utils", "mainUniverse", null, null);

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
      $sector = sector::get(22, 3);
      if ($sector->exists())
      {
         $flying.ware = SS_SH_K_M2;
         $main.type = ware::mainType($flying.ware);
         $sub.type = getSubtype($flying.ware);
         $flying.ware = create::flyingWare($main.type, $sub.type, 1, $sector, -21000, 7500, 40000, FALSE);
         $flying.ware->setFlyingWareBlueprint(TRUE);
         $flying.ware->setDiscovery(30000);
         $flying.ware->setInvincible(TRUE);
         wait(100);
         $flying.ware->player::setLFLTarget(TRUE, 200000);
      }

      data::set("guilds.data", $data);

// adjust pirate/yaki relations
      $array = getRaceShips(race::Pirates, classes::ship);
      gosub NeutralRelation;
      $array = getRaceShips(race::Yaki, classes::ship);
      gosub NeutralRelation;
      $array = getRaceStations(race::Pirates, classes::station);
      gosub NeutralRelation;
      $array = getRaceStations(race::Yaki, classes::station);
      gosub NeutralRelation;

      $table = [ SS_WARE_SPECIAL_DISCOVERY: 100, SS_WARE_R245: 20, SS_WARE_GLOWINGCRYSTAL: 20, SS_WARE_BLACKCRYSTAL: 50, SS_WARE_TRANSPCRYSTAL: 100, SS_WARE_YELLOWCRYSTAL: 250, SS_WARE_GREENCRYSTAL: 500, SS_WARE_BLUECRYSTAL: 1000, SS_WARE_REDCRYSTAL: 2500, SS_WARE_QUANTUMPR: 30, SS_WARE_FOCUSCR: 30 ];
      START this->call("plugin.guilds.addtoasteroid", $table, FALSE, TRUE);

      START this->call("plugin.guilds.sectors", null, "init", null, null);

      if ($script.engine <= 70)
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
         // the asteroid rebuild is slow, so it only runs once however many patch versions are applied
         $data["patch.asteroids.done"] = FALSE;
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
   race::addFlags(race::Corporation2, RaceFlag::Inactive);
   race::addFlags(race::SpareRace2, RaceFlag::Inactive);
   race::addFlags(race::Privateer, RaceFlag::FixedNotority);
   race::addFlags(race::Privateer, RaceFlag::NPC);
   race::addFlags(race::Privateer, RaceFlag::Organised);
   race::addFlags(race::Privateer, RaceFlag::Piloted);
   race::addFlags(race::Privateer, RaceFlag::PilotSubrace);
   race::addFlags(race::Privateer, RaceFlag::HasEconomy);
   race::removeFlags(race::Privateer, 2097152);
   race::removeFlags(race::Beryll, 2097152);
   race::addFlags(race::Beryll, RaceFlag::NPC);
   race::removeFlags(race::Industritech, 2097152);
   race::addFlags(race::Industritech, RaceFlag::NPC);
   race::removeFlags(race::Pioneer, 2097152);
   race::removeFlags(race::Pioneer, RaceFlag::Inactive);
   race::addFlags(race::Pioneer, RaceFlag::HasEconomy);
   race::addFlags(race::Pioneer, RaceFlag::NPC);
   race::addFlags(race::Pioneer, RaceFlag::Organised);
   race::addFlags(race::Pioneer, RaceFlag::TerranGroup);
   $race = race::Pioneer;
   $race->corpSetConnectedRace(race::Terran);
   $race->corpSetSpeakerRace(race::Terran);
   setNotoriety(race::Privateer, race::PlayerRace, Notoriety::Max);
   setNotoriety(race::Privateer, race::Argon, Notoriety::Neutral);
   setNotoriety(race::Argon, race::Privateer, Notoriety::Neutral);
   setNotoriety(race::Pioneer, race::Terran, Notoriety::Max);
   setNotoriety(race::Terran, race::Pioneer, Notoriety::Max);

   race::setWelcomeID(race::Privateer, 17001);
   race::setVoiceTextID(race::Privateer, 115);
   race::setWelcomeID(race::Pioneer, 17002);
   race::setVoiceTextID(race::Pioneer, 129);
   race::setRankPage(race::Pioneer, 842);

// Setup luxury wares
   foreach($ware, {
      SS_WARE_WINE, SS_WARE_GAMES, SS_WARE_MOTION, SS_WARE_PMETALS,
      SS_WARE_TOBACCO, SS_WARE_CLOTHES, SS_WARE_JEWELLERY, SS_WARE_PC,
      SS_WARE_SCULPTURE, SS_WARE_PAINTING, SS_WARE_TRANSLATE, SS_WARE_MEDIC,
      SS_WARE_SPORT, SS_WARE_HOLO, SS_WARE_LUXURYFOOD, SS_WARE_DRUGS
   })
   {
      setWareFlags($ware, WareFlag::Luxury);
   }

// set illegal wares
   $illegal.wares = { SS_WARE_PRIESTPETAL, SS_WARE_DPACKAGE };
   $illegal.races = {
      race::Argon, race::Boron, race::Split, race::Paranid,
      race::Teladi, race::Terran, race::Pioneer, race::OTAS,
      race::Atreus, race::NMMC, race::TerraCorp, race::Goner,
      race::Industritech
   };
   foreach($ware, $illegal.wares)
   {
      foreach($illegal.race, $illegal.races)
      {
         setWareIllegal($ware, $illegal.race, TRUE);
      }
   }

// setup equipment
   DOWAREFLAGS($ware, { SS_WARE_BOUNTYTRACK, SS_WARE_BOARDING_TELE, SS_WARE_MINERAL_ENH, SS_WARE_ADVJUMP_ACCEL, SS_WARE_ADVJUMP_FTL, SS_WARE_SHIELDBOOST }, WareFlag::Once | WareFlag::Equipment);
   DOWAREFLAGS($ware, { SS_WARE_SECRETSCANNER }, WareFlag::Once | WareFlag::Equipment | WareFlag::Software);
   DOWAREFLAGS($ware, { SS_WARE_CY_SCS, SS_WARE_DOCKING_EXT, SS_WARE_SW_TRADEEXT_2, SS_WARE_SW_TRADEEXT_3, SS_WARE_MERCNET }, WareFlag::Once | WareFlag::Equipment | WareFlag::Software);
   DOWAREFLAGS($ware, { SS_WARE_ESCAPECAP, SS_WARE_AUTOEJECT, SS_WARE_CAPT_CABIN, SS_WARE_CY_CARGOBEAM, SS_WARE_ADVJUMP_SOLAR, SS_WARE_ADVJUMP, SS_WARE_JD_ENERGY }, WareFlag::Once | WareFlag::Equipment | WareFlag::EquipmentVolume);
   DOWAREFLAGS($ware, { SS_WARE_CABIN_S, SS_WARE_CABIN_XL, SS_WARE_CABIN_F, SS_WARE_CABIN_L, SS_WARE_CABIN_M }, WareFlag::Equipment | WareFlag::EquipmentVolume);
   DOWAREFLAGS($ware, { SS_WARE_CABIN_S_O, SS_WARE_CABIN_XL_O, SS_WARE_CABIN_M_O, SS_WARE_CABIN_L_O, SS_WARE_CABIN_F_O }, WareFlag::Equipment | WareFlag::EquipmentVolume | WareFlag::Dummy | WareFlag::NoEject | WareFlag::NoPrice | WareFlag::Permanant);
   DOWAREFLAGS($ware, { SS_WARE_OVERTUNE, SS_WARE_OVERTUNE_IA, SS_WARE_OVERTUNE_POOR }, WareFlag::Equipment | WareFlag::Once | WareFlag::NoEject | WareFlag::NoPrice | WareFlag::Permanant);
   DOWAREFLAGS($ware, { SS_WARE_PACK_PIRACY, SS_WARE_PACK_COMBAT, SS_WARE_PACK_GENERAL, SS_WARE_PACK_MINING, SS_WARE_PACK_TRADE, SS_WARE_ADVJUMP_KIT }, WareFlag::EquipmentPack | WareFlag::EquipmentVolume | WareFlag::Equipment);
   DOWAREFLAGS($ware, { SS_WARE_L_BOUNTY, SS_WARE_LFL_UPGRADE, SS_WARE_WORMHOLE_TRACK }, WareFlag::Player | WareFlag::Once | WareFlag::Equipment);
   DOWAREFLAGS($ware, { SS_WARE_DPACKAGE, SS_WARE_CRYSTALLINE }, WareFlag::Permanant | WareFlag::Dummy | WareFlag::NoPrice | WareFlag::NoEject | WareFlag::Fluff);

   addEquipmentPack(SS_WARE_PACK_PIRACY, [ SS_WARE_SW_PIRACY: 1, SS_WARE_CY_SCS: 1, SS_WARE_TECH276: 1, SS_WARE_CY_CARGOBEAM: 1 ]);
   addEquipmentPack(SS_WARE_PACK_COMBAT, [ SS_WARE_SW_FIGHT_1: 1, SS_WARE_SW_FIGHT_2: 1, SS_WARE_MISSILEDEF: 1 ]);
   addEquipmentPack(SS_WARE_PACK_GENERAL, [ SS_WARE_TECH231: 1, SS_WARE_SCANNER2: 1, SS_WARE_SW_NAV_1: 1, SS_WARE_SW_SPECIAL_1: 1, SS_WARE_BOOST: 1 ]);
   addEquipmentPack(SS_WARE_PACK_MINING, [ SS_WARE_SW_MINE: 1, SS_WARE_TECH275: 1, SS_WARE_SW_SPECIAL_1: 1, SS_WARE_ORECOLLECTOR: 1 ]);
   addEquipmentPack(SS_WARE_PACK_TRADE, [ SS_WARE_TECH277: 1, SS_WARE_SW_TRADE_1: 1, SS_WARE_SW_TRADE_2: 1, SS_WARE_SW_TRADEEXT_2: 1, SS_WARE_BESTBUY: 1, SS_WARE_BESTSELL: 1 ]);
   addEquipmentPack(SS_WARE_ADVJUMP_KIT, [ SS_WARE_ADVJUMP: 1, SS_WARE_ADVJUMP_ACCEL: 1, SS_WARE_SW_NAV_1: 1 ]);

   wareSetInstallScript(SS_WARE_DOCKING_EXT, "plugin.guilds.dockingext", 20001);
   wareSetInstallScript(SS_WARE_OVERTUNE, "plugin.guilds.overtune", 20002);
   wareSetInstallScript(SS_WARE_ADVJUMP_SOLAR, "plugin.advjump.solar", 20003);
   wareSetInstallScript(SS_WARE_SHIELDBOOST, "plugin.guilds.shieldboost.check", 20004);

   wareAddDeployScript(SS_WARE_OWP_SMALL, "plugin.owp.deploy");
   wareAddDeployScript(SS_WARE_OWP_MEDIUM, "plugin.owp.deploy");
   wareAddDeployScript(SS_WARE_OWP_LARGE, "plugin.owp.deploy");

   upgradeAddCustom(SS_WARE_SPYSAT, SS_SH_SPYSAT);


// setup weapons
   addLaserRestrictions(SS_LASER_KH_ALPHA, { race::Khaak });
   addLaserRestrictions(SS_LASER_KH_BETA, { race::Khaak });
   addLaserRestrictions(SS_LASER_KH_GAMMA, { race::Khaak });
   addLaserRestrictions(SS_LASER_EMPE, {
      race::ATF, race::Darkspace, race::Terran, race::Pioneer,
      race::Xenon
   });
   addLaserRestrictions(SS_LASER_TR_PC, {
      race::ATF, race::Terran, race::Pioneer, race::Darkspace,
      race::Privateer
   });
   addLaserRestrictions(SS_LASER_FUSIONBEAM, {
      race::ATF, race::Terran, race::Pioneer, race::Darkspace,
      race::StrongArms
   });
   addLaserRestrictions(SS_LASER_PBC, {
      race::Argon, race::Boron, race::Pirates, race::Other,
      race::Guilds, race::Goner, race::OTAS, race::TerraCorp,
      race::Atreus, race::StrongArms, race::Dukes
   });
   addLaserRestrictions(SS_LASER_TRIBEAM, {
      race::Paranid, race::Beryll, race::Yaki, race::Industritech,
      race::Xenon, race::StrongArms
   });
   addLaserRestrictions(SS_LASER_PAL, {
      race::StrongArms, race::Split, race::Other, race::Xenon,
      race::Teladi, race::NMMC, race::Privateer
   });
   addLaserRestrictions(SS_LASER_EMRG, { race::Pioneer, race::Terran, race::ATF, race::Darkspace });
   addLaserRestrictions(SS_LASER_IRE, {
      race::Darkspace, race::Xenon, race::Argon, race::Boron,
      race::Split, race::Paranid, race::Teladi, race::Pirates,
      race::Goner, race::PlayerRace, race::Guilds, race::Other,
      race::Privateer, race::SpareRace2, race::Yaki, race::OTAS,
      race::TerraCorp, race::Atreus, race::NMMC, race::StrongArms,
      race::Beryll, race::Dukes, race::Industritech, race::Pioneer,
      race::Corporation2
   });
   addLaserRestrictions(SS_LASER_GPE, { race::Xenon, race::Beryll });
   addLaserRestrictions(SS_LASER_FUBL, { race::Teladi, race::Pirates });
   addLaserRestrictions(SS_LASER_HEPR, { race::Xenon });
   addLaserRestrictions(SS_LASER_PPG, { race::Paranid, race::Industritech, race::Beryll });
   addLaserRestrictions(SS_LASER_EMDA, { race::Beryll, race::Paranid, race::Yaki });
   addLaserRestrictions(SS_LASER_DMBC, { race::Xenon });
   addLaserRestrictions(SS_LASER_IONC, { race::Boron, race::OTAS, race::Argon, race::Atreus });
   addLaserRestrictions(SS_LASER_PBP, { race::StrongArms, race::Split, race::Privateer });
   addLaserRestrictions(SS_LASER_QSC, { race::Xenon });
   addLaserRestrictions(SS_LASER_PRG, {
      race::Argon, race::Boron, race::Atreus, race::Privateer,
      race::OTAS, race::TerraCorp
   });
   addLaserRestrictions(SS_LASER_PBE, { race::Split, race::StrongArms, race::Yaki });
   addLaserRestrictions(SS_LASER_EMP, {
      race::Terran, race::Pioneer, race::TerraCorp, race::ATF,
      race::Darkspace, race::Xenon
   });
   addLaserRestrictions(SS_LASER_FBL, { race::Paranid, race::Industritech, race::Beryll, race::Yaki });
   addLaserRestrictions(SS_LASER_PD, { race::Pirates, race::Dukes });
   addLaserRestrictions(SS_LASER_EBC, { race::Teladi, race::NMMC, race::Pirates, race::Privateer });

   shipType::setMakerRace(SS_SH_CN_STARGAZER, race::Boron);
   shipType::setMakerRace(SS_SH_CN_TP, race::Boron);
   shipType::setMakerRace(SS_SH_MERC_M1, race::Pirates);
   shipType::setMakerRace(SS_SH_MERC_M2, race::Pirates);
   shipType::setMakerRace(SS_SH_MERC_M7, race::Pirates);
   shipType::setMakerRace(SS_SH_MERC_M6, race::Pirates);
   shipType::setMakerRace(SS_SH_MERC_M8, race::Pirates);
   shipType::setMakerRace(SS_SH_MERC_M3, race::Pirates);
   shipType::setMakerRace(SS_SH_MERC_M3P, race::Pirates);
   shipType::setMakerRace(SS_SH_MERC_M4, race::Pirates);
   shipType::setMakerRace(SS_SH_MERC_M5, race::Pirates);
   shipType::setMakerRace(SS_SH_BH_M4, race::Split);
   shipType::setMakerRace(SS_SH_BH_M3, race::Argon);
   shipType::setMakerRace(SS_SH_AG_M4, race::Xenon);
   shipType::setMakerRace(SS_SH_AG_M6, race::Xenon);
   shipType::setMakerRace(SS_SH_AG_M1, race::Xenon);
   shipType::setMakerRace(SS_SH_AG_M3, race::Xenon);
   shipType::setSecondaryMakerRace(SS_SH_S_M3_ADV, race::Paranid);
   shipType::setSecondaryMakerRace(SS_SH_CN_STARGAZER, race::Terran);
   shipType::setSecondaryMakerRace(SS_SH_CN_TP, race::Paranid);
   shipType::setSecondaryMakerRace(SS_SH_MERC_M1, race::Split);
   shipType::setSecondaryMakerRace(SS_SH_MERC_M2, race::Split);
   shipType::setSecondaryMakerRace(SS_SH_MERC_M7, race::Split);
   shipType::setSecondaryMakerRace(SS_SH_MERC_M6, race::Split);
   shipType::setSecondaryMakerRace(SS_SH_MERC_M8, race::Split);
   shipType::setSecondaryMakerRace(SS_SH_MERC_M3, race::Split);
   shipType::setSecondaryMakerRace(SS_SH_MERC_M3P, race::Split);
   shipType::setSecondaryMakerRace(SS_SH_MERC_M4, race::Split);
   shipType::setSecondaryMakerRace(SS_SH_MERC_M5, race::Split);
   shipType::setSecondaryMakerRace(SS_SH_A_HYBRID, race::Terran);
   shipType::setSecondaryMakerRace(SS_SH_PI_M3, race::Terran);
   shipType::setSecondaryMakerRace(SS_SH_SA_M3, race::Terran);
   shipType::setSecondaryMakerRace(SS_SH_SA_M3P, race::Terran);
   shipType::setSecondaryMakerRace(SS_SH_FLAGSHIP, race::Argon);
   shipType::setSecondaryMakerRace(SS_SH_A_M2P, race::Terran);
   shipType::setSecondaryMakerRace(SS_SH_AG_M4, race::Split);
   shipType::setSecondaryMakerRace(SS_SH_AG_M3, race::Argon);
   shipType::setSecondaryMakerRace(SS_SH_AG_M6, race::Paranid);
   shipType::setSecondaryMakerRace(SS_SH_AG_M1, race::Paranid);
   shipType::setSecondaryMakerRace(SS_SH_AG_M1, race::Teladi);

// adjust sectors
   $sector = sector::get(0, 15);
   if ($sector->exists())
   {
      $sector.owner = $sector->getOwner();
      if ($sector.owner == race::Boron)
      {
         $sector->setOwner(race::Guilds);
         $read.text = text::read($page.id, 304);
         $sector->setOverrideRaceName($read.text);
         $table = $sector->getStationsTable();
         if ($table)
         {
            $key = table::next($table, null);
            while ($key)
            {
               $key->setOwner(race::Guilds);
               $key = table::next($table, $key);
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
   $data["key.boarding.tele"] = registerMenuHotkey("plugin.boarding.tele", InputType::Upgrades, $page.id, 3000, TRUE, null);
   $data["key.scs.claim"] = registerMenuHotkey("plugin.scs.claim", InputType::Upgrades, $page.id, 3081, TRUE, null);
   $data["key.cargobeam.hotkey"] = registerEventHotkey("plugin.cargobeam.hotkey", InputType::Upgrades, $page.id, 3030, null);
   $data["key.advjump.hotkey"] = registerMenuHotkey("plugin.advjump.hotkey", InputType::Menus, 7539, 37, TRUE, null);
   $data["key.advjump.hotkey.target"] = registerMenuHotkey("plugin.advjump.hotkey.target", InputType::Menus, 7539, 38, TRUE, null);
   $data["key.guilds.hotkey.overtune"] = registerMenuHotkey("plugin.guilds.hotkey.overtune", InputType::Upgrades, $page.id, 4030, TRUE, null);
   $data["key.tradesys.wsearch.hotkey"] = registerMenuHotkey("plugin.tradesys.wsearch.hotkey", InputType::Freight, 9616, 1, TRUE, null);
   $data["key.shieldboost"] = registerMenuHotkey("plugin.guilds.shieldboost.hotkey", InputType::Upgrades, $page.id, 4190, TRUE, null);
   $data["key.logistics"] = registerMenuHotkey("plugin.logistics.menu", InputType::Menus, $page.id, 4200, TRUE, null);

   $data["input.context"] = table::alloc();
   $data["input.context"]["guilds.main"] = input::addContext("guilds.main", InputContext::Trade, { Hotkey::SectorMap, 537 });

   if ($script.engine >= 72)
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
   objContextAdd("planet.econ", classes::dock, 59, $page.id, 1, "plugin.planets.info");
   objContextAdd("guild.board", classes::dock, 40, $page.id, 100, "plugin.guilds.menu");
   objContextAdd("guild.board.ship", classes::ship, 40, $page.id, 100, "plugin.guilds.menu");
   objContextAdd("bbs", classes::dock, 4, $page.id, 123, "plugin.bbs.menu");
   objContextAdd("guilds.cabin", classes::ship, 22, $page.id, 137, "plugin.guilds.cabinmenu");
   objContextAdd("guilds.capt", classes::station, 42, $page.id, 138, "plugin.guilds.relax");
   objContextAdd("guilds.wakeup", classes::station, 55, $page.id, 140, "plugin.guilds.relax");
   objContextAdd("guilds.deepscan", classes::asteroid, 68, $page.id, 141, "plugin.guilds.deepscan.menu");
   objContextAdd("cy.scs", classes::ship, 12, $page.id, 3086, "plugin.scs.objcontext");
   objContextAdd("guild.cargohack", classes::movableShip, 23, $page.id, 151, "plugin.guilds.equipmentcontext");
   objContextAdd("guild.overtune.on", classes::movableShip, 118, $page.id, 4031, "plugin.guilds.equipmentcontext");
   objContextAdd("guild.overtune.off", classes::movableShip, 119, $page.id, 4032, "plugin.guilds.equipmentcontext");

   commSetGlobal(classes::dock, null, "plugin.guilds.comm", TRUE);
   commSetGlobal(classes::ship, null, "plugin.guilds.comm", TRUE);

   addCustomCommand(9615, CmdMenu::special);
   addCustomCommand(9616, CmdMenu::special);
   addCustomCommand(9617, CmdMenu::special);
   addCustomCommand(9618, CmdMenu::special);
   addCustomCommand(9619, CmdMenu::special);
   addCustomCommand(9620, CmdMenu::special);

   commands::removeGlobal(COMMAND_ADVJUMP_AUTO, classes::ship, race::PlayerRace);

   commands::setGlobal(COMMAND_CYCROW_CLAIM, "plugin.scs.cmd", 50, classes::movableShip, null);
   commands::setGlobal(COMMAND_SHOPPING_LIST, "plugin.shopping.cmd", 50, classes::movableShip, null);
   commands::setGlobal(SHIPCOMMAND_9616, "plugin.tradesys.cmd.wsearch.pl", 50, classes::ship, race::PlayerRace);
   commands::setGlobal(SHIPCOMMAND_9617, "plugin.tradesys.cmd.lanalyse.pl", 50, classes::ship, race::PlayerRace);
   commands::setGlobal(COMMAND_CYCROW_JUMP, "plugin.advjump.cmd.jump", 10, classes::movableShip, null);
   commands::setGlobal(COMMAND_ADVJUMP_AUTO, "plugin.advjump.autojump", 10, classes::movableShip, race::PlayerRace);
   commands::setGlobal(COMMAND_SHIP_DOCKTENDER, "plugin.guilds.docktend.std", 50, classes::movableShip, null);
   commands::setGlobal(COMMAND_SHIP_TRADEROUTE, "plugin.tradesys.cmd.route.pl", 50, classes::ship, null);
   commands::removeGlobal(COMMAND_LOGISTICS_NETWORK, classes::ship, null);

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

   addGlobalSecondarySignal(SIGNAL_CREATED, null, classes::factory, "plugin.guilds.signal.facbuild", 20, "guild.fac.build");
   addGlobalSecondarySignal(SIGNAL_KILLED, null, classes::ship, "plugin.guilds.signal.kill", 100, "guild.ship.kill");
   addGlobalSecondarySignal(SIGNAL_KILLED, null, classes::station, "plugin.guilds.signal.kill", 100, "guild.station.kill");
   addGlobalSecondarySignal(SIGNAL_CHANGESECTOR, null, classes::ship, "plugin.guilds.signal.chsec", 100, "guild.chsec");
   addGlobalSecondarySignal(SIGNAL_CREATED, null, classes::station, "plugin.guilds.signal.created", 90, "guilds.station.create");
   addGlobalSecondarySignal(SIGNAL_CREATED, null, classes::ship, "plugin.guilds.signal.created", 90, "guilds.ship.create");

   setWingCommandMenu(COMMAND_CYCROW_WING_JUMP, "plugin.advjump.menu.event", TRUE);

   wingSetCommandUpgrade(COMMAND_CYCROW_WING_JUMP, SS_WARE_SW_NAV_1);

   setWingGlobalCommandScript(COMMAND_CYCROW_WING_JUMP, race::PlayerRace, "plugin.advjump.cmd.wing", 50);

   addScriptOptions("plugin.guilds.config.start", $page.id, 109);

   god::registerEvent("plugin.guilds.god.event", 100);
   input::registerInfoScript("advjump.solar", classes::ship, "plugin.advjump.shipinfo");

   diplomacy::setCultureBonus(race::Privateer, 20, $page.id, 92000);
   if not (diplomacy::getInfluence(race::PlayerRace, race::Privateer))
      diplomacy::setInfluence(race::PlayerRace, race::Privateer, 0);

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
   commSetGlobal(classes::ship, null, "plugin.casino.comm", TRUE);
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
               $obj->setRelation(PLAYERSHIP, relation::neutral);
            $obj->setRelation(race::PlayerRace, relation::neutral);
         }
      }
   }
}


function void addLaserRestrictions($laser, $races)
{
   foreach($race, $races)
   {
      laser::addRestriction($laser, $race);
   }
}
