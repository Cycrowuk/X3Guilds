#VERSION 11
#DESCRIPTION "Guilds: Patch existing save games"

// main function
// $a.version = version of the patch to apply
//    - This can be a number or a string, a string applys a specific patch
// $a.delay = delay in milliseconds between each patch, this is used to prevent the game from freezing when applying a patch that takes a long time to complete
function main(NUMBER|STRING $a.version "Version", NUMBER $a.delay "Delay")
{
   $Guild.Data = data::get("guilds.data");

   // update asteroids to correct model types
   if ($a.version == "asteroid")
   {
      $x = getMaxSectorX();
      while ($x)
      {
         dec($x);
         $y = getMaxSectorY();
         while ($y)
         {
            dec($y);
            $sector = sector::get($x, $y);
            gosub DoAsteroids;
         }
      }

   }
   // patch in the NewHome sector, this will remove all stations and wrecks from the sector and load the new map
   else if ($a.version == "NewHome")
   {
      $sector = sector::get(23, 0);
      if ($sector->exists())
      {
         $table = $sector->getStationsTable();
         if ($table)
         {
            $key = tableNext($table, null);
            while ($key)
            {
               $key->disableRebuild();
               $key->destruct(TRUE);
               $key = tableNext($table, $key);
            }
         }

         DeleteArray($sector->sector::customObjects());
         foreach($obj, $sector->getWrecks()) {
            $obj->destruct(TRUE);
            $sector->removeWreck($obj);
         }

         $sector->clearWrecks();
         $sector->setSectorTextID(15016);
         $sector->setSectorDescriptionID(15016);
         loadMap("patch_newhome");
      }

   }
   else if ($a.version == 8)
   {
      $sector = sector::get(7, 16);
      if ($sector->exists())
      {
         $owner = $sector->getOwner();
         if ($owner == race::Yaki)
         {
            $table = $sector->getStationsTable();
            if ($table)
            {
               $key = tableNext($table, null);
               while ($key)
               {
                  $owner = $key->getOwner();
                  if not ($owner == race::Pirates)
                     $key->setOwner(race::Yaki);
                  $key = tableNext($table, $key);
               }
            }
         }
      }

      $sector = sector::get(20, 13);
      if ($sector->exists())
      {
         $station = findStation($sector, classes::shipyard, race::Teladi, null, null, null, null, null);
         if ($station->exists())
         {
            $type = SS_DOCK_A_TRADE;
            $station->removeProduct($type);
            $type = SS_DOCK_TR_SMALLTRADE;
            $station->addProduct($type);
            $type = SS_SH_A_TL;
            $station->removeProduct($type);
         }
      }
      $sector = sector::get(20, 14);
      if ($sector->exists())
      {
         $station = findStation($sector, classes::shipyard, race::Teladi, null, null, null, null, null);
         if ($station->exists())
         {
            $type = SS_SH_A_TL;
            $station->removeProduct($type);
         }
      }

   }
   else if ($a.version == 16 || $a.version == 17)
   {
      if ($a.version == 17)
      {
         $sector = sector::get(5, 5);
         if ($sector->exists())
         {
            $station = findStation($sector, classes::shipyard, race::Teladi, null, null, null, null, null);
            if ($station->exists())
            {
               $ware = SS_SH_T_M7_TALON;
               $station->addProduct($ware);
               $ware = SS_SH_T_M7_TERN;
               $station->addProduct($ware);
            }
         }
      }
      $sector = sector::get(3, 5);
      if ($sector->exists())
      {
         $array = god::getProposedType($sector, null, null);
         $size = array::size($array);
         $array = $sector->getStations();
         $station.i = array::size($array);
         if ($station.i > 10 || $size > 10)
         {
            while ($station.i)
            {
               dec($station.i);
               $station = $array[$station.i];
               gosub DestroyStation;
            }
            $array = god::getProposedType($sector, null, null);
            if ($array)
            {
               $station.i = array::size($array);
               while ($station.i)
               {
                  dec($station.i);
                  $station.id = $array[$station.i];
                  god::removeProposed($station.id);
               }
            }
            loadMap("Guilds_Patch_16");
            $array = god::getProposedType($sector, null, null);
         }
      }

   }
   else if ($a.version == 15)
   {
      $sector = sector::get(23, 3);
      if ($sector->exists())
      {
         $dock = findStation($sector, classes::equipDock, race::Corporation1, null, null, null, null, null);
         if ($dock->exists())
         {
            $dock->addProduct(SS_WARE_SHIELDBOOST);
            $dock->addProduct(SS_WARE_SHIELDCORE);
         }
         $dock = findStation($sector, classes::shipyard, race::Corporation1, null, null, null, null, null);
         if ($dock->exists())
         {
            $ware = SS_FAC_TR_SC_PL;
            $dock->addProduct($ware);
         }
         $station = create::station(SS_FAC_TR_SC_PL, race::Corporation1, $sector, -41206, 15213, 16607);
         $station->addDefaultWares();
         $tmp = $station->getMaxShield();
         $station->setShield($tmp);
         $station->removeProduct(SS_WARE_SHIELDCORE);
         $station->addProduct(SS_WARE_SHIELDCORE);
      }

   }
   else if ($a.version == 14)
   {
      $tmp = getGameStartGroupID();
      if ($tmp == 10600)
         PLAYERSHIP->addWare(1, SS_WARE_WORMHOLE_TRACK);

   }
   else if ($a.version == 12)
   {
      $sector = sector::get(8, 5);
      if ($sector->exists())
      {
         $aShips = findShip($sector, SS_SH_AG_M1, race::FriendRace, Find::Multiple, null, null, 100, null);
         if (isDataType($aShips, DATATYPE_ARRAY))
         {
            $i = array::size($aShips);
            while ($i)
            {
               dec($i);
               $ship = $aShips[$i];
               $ship->setOwner(race::SpareRace1);
            }
         }
         else if ($aShips->exists())
         {
            $aShips->setOwner(race::SpareRace1);
         }
      }

   }
   else if ($a.version == 11)
   {
      $sector = sector::get(4, 2);
      if ($sector->exists())
      {
         $station = findStation($sector, SS_DOCK_T_EQUIP, race::Teladi, null, null, null, null, null);
         if ($station->exists())
            $station->addProduct(SS_WARE_CY_SCS);
      }
      $sector = sector::get(9, 8);
      if ($sector->exists())
      {
         $station = findStation($sector, SS_DOCK_T_EQUIP, race::Teladi, null, null, null, null, null);
         if ($station->exists())
            $station->addProduct(SS_WARE_CY_SCS);
      }
      $sector = sector::get(20, 9);
      if ($sector->exists())
      {
         $station = findStation($sector, SS_DOCK_T_EQUIP, race::Teladi, null, null, null, null, null);
         if ($station->exists())
            $station->addProduct(SS_WARE_CY_SCS);
      }

   }
   else if ($a.version == 10)
   {
      $hq = array::get2DValue($Guild.Data, "assassin", "hq");
      if ($hq)
      {
         $hq = $hq["obj"];
         if ($hq->exists())
         {
            if ($hq->isClass(classes::ship))
            {
               $speaker = $hq->getPilotSpeaker();
               if not ($speaker)
               {
                  $hq->call("lib.cycrow.createspeaker", race::Paranid);
               }
            }
         }
      }

   }
   else if ($a.version == 9)
   {
      $owner = race::Corporation1;
      $sector = sector::get(23, 0);
      if ($sector->exists())
      {
         gosub ChangeSectorOwner;
         $sector->setSectorCore(TRUE);
         $sector->setMusicTrack(6015);
         $sector->setMusicFixed(TRUE);
      }
      $sector = sector::get(22, 0);
      if ($sector->exists())
         gosub ChangeStationOwner;
      $sector = sector::get(23, 1);
      if ($sector->exists())
         gosub ChangeSectorOwner;
      $sector = sector::get(23, 2);
      if ($sector->exists())
         gosub ChangeSectorOwner;
      $sector = sector::get(23, 3);
      if ($sector->exists())
      {
         gosub ChangeSectorOwner;
         $sector->setSectorCore(TRUE);
         $sector->setCapital(TRUE);
      }

   }
   else if ($a.version == 7)
   {
      $tmp = "asteroid";
      this->call("plugin.guilds.patch", $tmp, 0);

      if (array::get2DValue($Guild.Data, "assassin", "member"))
      {
         $guild.level = array::get2DValue($Guild.Data, "assassin", "level");
         if ($guild.level > 5)
         {
            $exp = array::get2DValue($Guild.Data, "assassin", "exp");
            eventSend("guild.assassin.level", PLAYERSHIP, $guild.level, $exp);
         }
      }

   }
   else if ($a.version == 6)
   {
      $tmp = "asteroid";
      this->call("plugin.guilds.patch", $tmp, 0);

      $sector = sector::get(19, 13);
      if ($sector->exists())
      {
         $flags = Find::ExcludeGates | Find::Hyperspeed;
         $gate = findGate($flags, $sector, null, null);
         if ($gate->exists())
         {
            $gate->setRotation(32768, 0, 0);
         }
      }

   }
   else if ($a.version == 5)
   {
      $hq = array::get2DValue($Guild.Data, "merc", "hq");
      if ($hq)
      {
         $array.sales = $hq["sales"];
         $guild.level = array::get2DValue($Guild.Data, "merc", "level");
         $hq = $hq["obj"];
         if ($hq->exists())
         {
            $hq->setOverrideNameID(89030);
            if (array::get2DValue($Guild.Data, "merc", "member"))
               $hq->call("plugin.guilds.adjusthq", $guild.level, $array.sales);
         }
      }
      $hq = array::get2DValue($Guild.Data, "merc", "shipyard");
      if ($hq)
      {
         $hq = $hq["obj"];
         if ($hq->exists())
            $hq->setOverrideNameID(91563);
      }

      $military = $Guild.Data["military.argon"];
      if ($military)
      {
         $military["agent"] = 152;
         $military["agent.greet"] = 100200;
         $military["agent.resign"] = 100201;
         $military["agent.page"] = 121;
         $military["agent.face"] = 102;
      }
      $military = $Guild.Data["military.terran"];
      if ($military)
      {
         $military["agent"] = 152;
         $military["agent.greet"] = 110004;
         $military["agent.resign"] = 110005;
         $military["agent.page"] = 125;
         $military["agent.face"] = 1133;
         $ranks = $military["ranks"];
         $ranks[1] = 11001;
         $ranks[2] = 11002;
         $ranks[3] = 11003;
         $ranks[4] = 11004;
         $ranks[5] = 11005;
         $ranks[6] = 11006;
         $ranks[7] = 11007;
         $ranks[8] = 11008;
         $ranks[9] = 11009;
         $ranks[10] = 11010;
      }

      $x = getMaxSectorX();
      while ($x)
      {
         dec($x);
         $y = getMaxSectorY();
         while ($y)
         {
            dec($y);
            $sector = sector::get($x, $y);
            gosub DoAsteroids;
         }
      }

      $sector = sector::get(12, 15);
      if ($sector->exists())
      {
         $shipyard = findStation($sector, SS_FAC_A_SHIP, race::Paranid, null, null, null, null, null);
         if ($shipyard->exists())
         {
            $x = $shipyard->getX();
            $y = $shipyard->getY();
            $z = $shipyard->getZ();
            $station = $shipyard;
            gosub DestroyStation;
            $shipyard = create::station(SS_FAC_P_SHIP, race::Paranid, $sector, $x, $y, $z);
            $ware = SS_FAC_P_ARMS_1;
            $shipyard->addProduct($ware);
            $ware = SS_FAC_P_UPGRADE_L;
            $shipyard->addProduct($ware);
            $ware = SS_SH_P_M7;
            $shipyard->addProduct($ware);
            $ware = SS_SH_P_M3P;
            $shipyard->addProduct($ware);
            $ware = SS_SH_P_M3;
            $shipyard->addProduct($ware);
            $ware = SS_SH_P_M4;
            $shipyard->addProduct($ware);
            $ware = SS_SH_P_M4_2;
            $shipyard->addProduct($ware);
            $ware = SS_SH_P_M4P;
            $shipyard->addProduct($ware);
            $ware = SS_SH_P_M5;
            $shipyard->addProduct($ware);
            $ware = SS_SH_P_TM;
            $shipyard->addProduct($ware);
            $ware = SS_SH_P_TSP;
            $shipyard->addProduct($ware);
            $ware = SS_SH_P_TP;
            $shipyard->addProduct($ware);
         }
      }
      $sector = sector::get(3, 4);
      if ($sector->exists())
      {
         $station = findStation($sector, SS_FAC_A_SHIP, race::Pirates, null, null, null, null, null);
         if ($station->exists())
         {
            $x = $station->getX();
            $y = $station->getY();
            $z = $station->getZ();
            gosub DestroyStation;
            $shipyard = create::station(SS_FAC_PI_SHIP_BIG, race::Pirates, $sector, $x, $y, $z);
            $ware = SS_FAC_PI_UPGRADE_S;
            $shipyard->addProduct($ware);
            $ware = SS_FAC_PI_UPGRADE_M;
            $shipyard->addProduct($ware);
            $ware = SS_FAC_PI_IBL;
            $shipyard->addProduct($ware);
            $ware = SS_FAC_PI_PD;
            $shipyard->addProduct($ware);
            $ware = SS_DOCK_PIRATES;
            $shipyard->addProduct($ware);
            $ware = SS_DOCK_PI_ANARCHY;
            $shipyard->addProduct($ware);
            $ware = SS_SH_PI_M8;
            $shipyard->addProduct($ware);
            $ware = SS_SH_PI_M1_P;
            $shipyard->addProduct($ware);
            $ware = SS_SH_PI_M2_P;
            $shipyard->addProduct($ware);
            $ware = SS_SH_PI_M7_P;
            $shipyard->addProduct($ware);
            $ware = SS_SH_PI_M6_P;
            $shipyard->addProduct($ware);
            $ware = SS_SH_PI_M6P;
            $shipyard->addProduct($ware);
            $ware = SS_SH_A_M6_P;
            $shipyard->addProduct($ware);
            $ware = SS_SH_T_M6_P;
            $shipyard->addProduct($ware);
            $ware = SS_SH_A_M3P_P;
            $shipyard->addProduct($ware);
            $ware = SS_SH_T_M3_P;
            $shipyard->addProduct($ware);
            $ware = SS_SH_T_M3P_P;
            $shipyard->addProduct($ware);
            $ware = SS_SH_A_M3_P_2;
            $shipyard->addProduct($ware);
            $ware = SS_SH_A_M3_P_1;
            $shipyard->addProduct($ware);
            $ware = SS_SH_PI_M3;
            $shipyard->addProduct($ware);
            $ware = SS_SH_PI_M3P_P;
            $shipyard->addProduct($ware);
            $ware = SS_SH_PI_M3P_PROTO_P;
            $shipyard->addProduct($ware);
            $ware = SS_SH_A_M3P_ADV_P;
            $shipyard->addProduct($ware);
            $ware = SS_SH_A_M4_P;
            $shipyard->addProduct($ware);
            $ware = SS_SH_T_M4_P_3;
            $shipyard->addProduct($ware);
            $ware = SS_SH_A_M4P_P;
            $shipyard->addProduct($ware);
            $ware = SS_SH_S_M4_P;
            $shipyard->addProduct($ware);
            $ware = SS_SH_PI_MANDALAY;
            $shipyard->addProduct($ware);
            $ware = SS_SH_T_M5_P_1;
            $shipyard->addProduct($ware);
            $ware = SS_SH_T_M5_P_3;
            $shipyard->addProduct($ware);
            $ware = SS_SH_T_M5P_P;
            $shipyard->addProduct($ware);
            $ware = SS_SH_TL_P;
            $shipyard->addProduct($ware);
            $ware = SS_SH_PI_TM_P;
            $shipyard->addProduct($ware);
            $ware = SS_SH_PI_TS_P;
            $shipyard->addProduct($ware);
            $ware = SS_SH_PI_TS_AT;
            $shipyard->addProduct($ware);
            $ware = SS_SH_PI_TP;
            $shipyard->addProduct($ware);
         }
      }
   }
   return null;


}

sub DoAsteroids()
{
   if ($sector->exists())
   {
      $table = $sector->getAsteroidsTable();
      if ($table)
      {
         $key = tableNext($table, null);
         while ($key)
         {
            $asteroid = $key;
            $key = tableNext($table, $key);
            $ware = $asteroid->getResourceType();
            if ($ware == SS_WARE_METAL || $ware == SS_WARE_SILICON)
            {
               $waretype = $asteroid->getType();
               $subtype = getSubtype($waretype);
               $yield = $asteroid->getYield();
               $pos.x = $asteroid->getX();
               $pos.y = $asteroid->getY();
               $pos.z = $asteroid->getZ();
               $is.scanned = $asteroid->isAsteroidScanned();
               $rot.alpha = $asteroid->getRotationAlpha();
               $rot.beta = $asteroid->getRotationBeta();
               $rot.gamma = $asteroid->getRotationGamma();
               $cansee.hidden = $asteroid->getShowHidden();
               $hidden.wares = $asteroid->getHiddenWares();
               $is.known = $asteroid->isKnown();
               if ($hidden.wares)
               {
                  $hidde.wares.points = table::alloc();
                  $h.ware = tableNext($hidden.wares, null);
                  while ($h.ware)
                  {
                     $points = $asteroid->getHiddenWarePoints($h.ware);
                     $hidde.wares.points[$h.ware] = $points;
                     $h.ware = tableNext($hidden.wares, $h.ware);
                  }
               }
               $points = $asteroid->getDiscovery();
               $asteroid->destruct(TRUE);
               if not ($yield > 0)
                  $yield = utils::randomFrom(1, 10);
               if ($ware == SS_WARE_METAL)
               {
                  $asteroid = create::asteroid($subtype, $sector, 5, $yield, $pos.x, $pos.y, $pos.z);
               }
               else
               {
                  $asteroid = create::asteroid($subtype, $sector, 9, $yield, $pos.x, $pos.y, $pos.z);
               }
               if ($asteroid->exists())
               {
                  $asteroid->setKnown($is.known);
                  $asteroid->setAsteroidScanned($is.scanned);
                  $asteroid->setRotation($rot.alpha, $rot.beta, $rot.gamma);
                  $asteroid->setShowHidden($cansee.hidden);
                  $asteroid->setDiscovery($points);
                  if ($hidden.wares)
                  {
                     $ware = tableNext($hidden.wares, null);
                     while ($ware)
                     {
                        $amt = $hidden.wares[$ware];
                        $points = $hidde.wares.points[$ware];
                        $asteroid->addHiddenWare($ware, $amt, $points);
                        $ware = tableNext($hidden.wares, $ware);
                     }
                  }
               }
            }
         }
      }
   }
}



sub ChangeSectorOwner()
{
   $sector->setOwner($owner);
   $table = $sector->getSectorGates(TRUE);
   gosub ChangeOwner;
   gosub ChangeStationOwner;
}


sub ChangeStationOwner()
{
   $table = $sector->getStationsTable();
   gosub ChangeOwner;
}


sub ChangeOwner()
{
   if ($table)
   {
      if (isDataType($table, DATATYPE_TABLE))
      {
         $key = tableNext($table, null);
         while ($key)
         {
            $check.owner = $key->getOwner();
            if ($check.owner != race::PlayerRace)
               $key->setOwner($owner);
            $key = tableNext($table, $key);
         }
      }
      else if (isDataType($table, DATATYPE_ARRAY))
      {
         $key.i = array::size($table);
         while ($key.i)
         {
            dec($key.i);
            $key = $table[$key.i];
            $check.owner = $key->getOwner();
            if ($check.owner != race::PlayerRace)
               $key->setOwner($owner);
         }
      }
   }
}



sub DestroyStation()
{
   $owner = $station->getOwner();
   if ($owner != race::PlayerRace)
   {
      $pause = FALSE;
      $aShips = $station->getDockedShips();
      if ($aShips)
      {
         $i = array::size($aShips);
         while ($i)
         {
            dec($i);
            $s = $aShips[$i];
            $owner = $s->getOwner();
            if ($owner == race::PlayerRace)
            {
               START $s->call("!move.undock");
               $pause = TRUE;
            }
         }
      }
      $aShips = $station->getOwnedShips(classes::ship);
      if ($aShips)
      {
         $i = array::size($aShips);
         while ($i)
         {
            dec($i);
            $s = $aShips[$i];
            $owner = $s->getOwner();
            if ($owner != race::PlayerRace)
            {
               $s->destruct(TRUE);
            }
         }
      }
      if ($pause)
         wait(500);
      $station->disableRebuild();
      $station->destruct(TRUE);
   }
}

// function to delete all objects in an array
function DeleteArray(ARRAY $a.array)
{
   if ($a.array)
   {
      foreach($obj, $a.array)
      {
         if ($obj->exists())
            $obj->destruct(TRUE);
      }
   }
}