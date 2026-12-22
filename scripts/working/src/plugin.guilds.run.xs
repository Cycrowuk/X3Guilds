#VERSION 10
#DESCRIPTION "Guilds: Main run script"

// ---------------------------------------------------------------
// Debug logging. Uncomment the next line to write progress messages
// to the player logbook. With it commented out, the DBG calls are
// removed at compile time and add nothing to the script.
// ---------------------------------------------------------------
//#define DEBUG

#ifdef DEBUG
#define DBG(msg) sendLogSprintf(PlayerLog::Debug, msg, null, null, null, null, null)
#define DBG1(msg, p1) sendLogSprintf(PlayerLog::Debug, msg, p1, null, null, null, null)
#define DBG2(msg, p1, p2) sendLogSprintf(PlayerLog::Debug, msg, p1, p2, null, null, null)
#define DBG3(msg, p1, p2, p3) sendLogSprintf(PlayerLog::Debug, msg, p1, p2, p3, null, null)
#else
#define DBG(msg)
#define DBG1(msg, p1)
#define DBG2(msg, p1, p2)
#define DBG3(msg, p1, p2, p3)
#endif


#include "lib/lib.main.universe.xs"

function main(VARBOOLEAN $a.restart "Restarting?")
{
   $old.pid = data::get("guilds.run");
   if ($old.pid)
   {
      if (isGlobalTaskRunning($old.pid))
      {
         if ($a.restart)
            killGlobalScript($old.pid);
         else
            return null;
      }
   }

   $pid = script::PID();
   data::set("guilds.run", $pid);
   DBG1("Guilds: run script started, pid %s", $pid);

   $page.id = data::get("pageid.guilds");

   if not (PLAYERSHIP->exists()) wait(2000);

   $last.player.sector = PLAYERSHIP->getSector();
   $last.seta = player::isSETA();

   $guild.time = 2;

// number of main loops between runs of the heavier / spawned jobs (like $guild.time)
   $time.econ = 10;
   $time.stock = 10;
   $time.contested = 5;
   $econ.time = 0;
   $stock.time = 0;
   $contested.time = 0;

// number of guild cycles to wait before (re)starting a HQ / shipyard build
   $count.hqbuild = 5;

   $bounty.array = array::create("bounty", "assassin", null, null, null);

   wait(1000);

// only the instance registered in guilds.run keeps looping, so a duplicate instance ends itself
   while (data::get("guilds.run") == $pid)
   {
      DBG("Guilds: starting run loop");

// settings/data can be replaced by other scripts, so fetch them every loop
      gosub RefreshData;
      if (!$tSettings || !$tData)
      {
         DBG("Guilds: settings or data missing, waiting");
         wait(5000);
         continue ;
      }

// Check for new version of script and restart
      if (checkVersion())
      {
         DBG("Guilds: new script version found, restarting");
         START this->call("plugin.guilds.run", TRUE);
         return null;
      }

      wait(2000);
// check to resume SETA
      gosub CheckSETA;
      wait(10);
      gosub DoWormholes;
      wait(10);

      if ($guild.time <= 0)
      {
// process each guild
         DBG("Guilds: guild cycle");
         gosub DoBountyGuild;
         wait(10);
         gosub DoAssassins;
         wait(10);
         gosub DoNavigator;
         wait(10);
         gosub DoMerchants;
         wait(10);
         gosub DoMercs;
         wait(10);
         gosub DoSmugglers;
         wait(10);
         $guild.time = 10;
      }
      dec($guild.time);


// process events
      if ($econ.time <= 0)
      {
         DBG("Guilds: econ events");
         gosub DoEconEvents;
         wait(10);
         $econ.time = $time.econ;
      }
      dec($econ.time);

      if ($stock.time <= 0)
      {
         DBG("Guilds: fill stocks");
         gosub FillStocks;
         wait(10);
         $stock.time = $time.stock;
      }
      dec($stock.time);

      $array = $tData["ware.buying"];
      gosub ExpireTrades;
      $array = $tData["ware.selling"];
      gosub ExpireTrades;
      wait(10);

// check tracked bounties
      gosub CheckTrackedBounties;
      wait(10);

// only start this every few loops so instances don't pile up
      if ($contested.time <= 0)
      {
         DBG("Guilds: starting docontested");
         START this->call("plugin.guilds.docontested");
         wait(10);
         $contested.time = $time.contested;
      }
      dec($contested.time);

   }

   // ==========================
   DBG("Guilds: ending run loop");
   return null;


// ==========================
// ==========================
}


sub RefreshData()
{
   $tSettings = data::get("guilds.config");
   $tData = data::get("guilds.data");
}


//Check if the player has SETA on and if it should be resumed

sub CheckSETA()
{
   if (PLAYERSHIP->exists())
   {
      // disable SETA if idle for more than 2 hours
      if (player::isSETA())
      {
         if (player::getIdleTime() > 7200) player::activateSETA(FALSE);
      }

      // check if we should resume SETA
      if ($tSettings["seta.resume"])
      {
         if (PLAYERSHIP->isTaskRunning(0))
         {
            $senseitivity = $tSettings["seta.sensitivity"];
            if not ($senseitivity)
               $senseitivity = 2;
            $senseitivity = $senseitivity * 1000;
            $current.player.sector = PLAYERSHIP->getSector();
            if ($last.player.sector != $current.player.sector)
            {
               if ($seta.timer)
               {
                  $current.timer = getGameTimeMs();
                  $time = timerCompare($seta.timer, $current.timer);
                  $seta.timer = null;
                  if ($time > 0 && $time < $senseitivity)
                     player::activateSETA(TRUE);
               }
            }
            $is.seta = player::isSETA();
            if ($last.seta && $last.seta != $is.seta)
            {
               if ($last.player.sector != $current.player.sector)
                  player::activateSETA(TRUE);
               else
                  $seta.timer = getGameTimeMs();
            }
            $last.player.sector = $current.player.sector;
            $last.seta = $is.seta;
            wait(100);
            endsub;
         }
      }

      $seta.timer = null;
      $current.player.sector = PLAYERSHIP->getSector();
// keep the last known state current, otherwise it goes stale and can cause a false resume later
      $last.player.sector = $current.player.sector;
      $last.seta = player::isSETA();
   }
}


// ==========================
// ==========================

sub CheckTrackedBounties()
{
   $player.sector = PLAYERSHIP->getSector();

   $table = $tData["tracked.bounty"];
   if ($table)
   {
      $next.key = tableNext($table, null);
      while ($next.key)
      {
         $key = $next.key;
         $next.key = tableNext($table, $next.key);

         $found = FALSE;

         $i = array::size($bounty.array);
         while ($i)
         {
            dec($i);
            $guild = $bounty.array[$i];
            $guild.table = null;
            $guild.data = $tData[$guild];
            if ($guild.data)
               $guild.table = $guild.data["bounties"];
            if ($guild.table)
            {
               if ($guild.table[$key])
               {            
                  $ship = $guild.table[$key]["ship"];
                  if ($ship->exists())
                  {
                     $ship.owner = $ship->getOwner();
                     if ($ship.owner != race::PlayerRace)
                     {
                        $found = TRUE;

                        // track the bounty if the player has the tracking device
                        $is.tracked = FALSE;
                        if (PLAYERSHIP->getWareCount(SS_WARE_BOUNTYTRACK))
                        {
                           $ship.sector = $ship->getSector();
                           if ($ship.sector == $player.sector)
                              $is.tracked = TRUE;
                        }

                        if ($is.tracked)
                        {
                           $tracked.name = $ship->getData("bounty.track");
                           if not ($tracked.name)
                           {
                              $ship.name = $ship->getName();
                              $ship->setData("bounty.track", $ship.name);
                              $text = sprintfReadtext($page.id, 1138, $ship.name, null, null, null, null);
                              $ship->setName($text);
                           }
                           $tracked.last = $ship->getData("bounty.track.last");
                           $current.time = player::getTime();
                           if (!$tracked.last || $current.time > ($tracked.last + 240))
                           {
                              $dist = distance(PLAYERSHIP, $ship);
                              $scanner = PLAYERSHIP->getScannerRange();
                              if ($scanner >= $dist)
                              {
                                 audio::play(924);
                                 START voice::speak(TextPage::MiscVoice, 1308, 60);
                                 $tracked.last = player::getTime();
                                 $ship->setData("bounty.track.last", $tracked.last);
                                 wait(100);
                              }
                           }
                           wait(1);
                        }
                        else
                        {
                           $tracked.name = $ship->getData("bounty.track");
                           if ($tracked.name)
                           {
                              $ship->setName($tracked.name);
                              $ship->setData("bounty.track", null);
                           }
                        }
                        break;
                     }
                     else
                     {
// the bounty is now owned by the player, put the original name back
                        $tracked.name = $ship->getData("bounty.track");
                        if ($tracked.name)
                        {
                           $ship->setName($tracked.name);
                           $ship->setData("bounty.track", null);
                        }
                     }
                  }                     
                  wait(1);
               }
            }
         }

         if not ($found) table::remove($table, $key);
      }
   }
}


// ==========================
// ==========================

sub DoMercs()
{
   $guild = "merc";
   gosub CheckHQ;
   gosub CheckShipyard;
   this->call("plugin.guilds.createtrades", $guild, 15, 30, TRUE);
   this->call("plugin.guilds.createtrades", $guild, 15, 30, FALSE);
   gosub CreateTasks;
}


// ==========================
// ==========================

sub DoMerchants()
{
   $guild = "merchant";
   gosub CheckHQ;
   gosub CheckShipyard;
   this->call("plugin.guilds.createtrades", $guild, 40, 55, TRUE);
   this->call("plugin.guilds.createtrades", $guild, 40, 55, FALSE);
   this->call("plugin.guilds.merchantnet");
}


// ==========================
// ==========================

sub DoSmugglers()
{
   $guild = "smuggle";
   gosub CheckHQ;
   gosub CheckShipyard;
}


// ==========================
// ==========================

sub DoNavigator()
{
   $guild = "taxi";
   gosub CheckHQ;
   gosub CheckShipyard;

   $guild.table = $tData[$guild];
   if ($guild.table)
      this->call("plugin.guilds.createpassenger", $guild.table);
}


// ==========================
// ==========================

sub DoAssassins()
{
   $guild = "assassin";
   gosub CheckHQ;
   gosub CheckShipyard;
   $bounty.type = 4;
   gosub DoBounties;
}


// ==========================
// ==========================

sub DoBountyGuild()
{
   $guild = "bounty";
   gosub CheckHQ;
   gosub CheckShipyard;
   $bounty.type = null;
   gosub DoBounties;
}


sub DoBounties()
{
   $guild.table = $tData[$guild];
   if not ($guild.table)
      endsub;
   $tBounties = $guild.table["bounties"];
   if not ($tBounties)
   {
      $tBounties = table::alloc();
      $guild.table["bounties"] = $tBounties;
   }

// check and remove non existant bounties
   $key = tableNext($tBounties, null);
   while ($key)
   {
      $ship = $key;
      $key = tableNext($tBounties, $key);
      if ($ship->exists())
         $ship.owner = $ship->getOwner();
      if not ($ship->exists())
         tableRemove($tBounties, $ship);
      else if ($ship.owner == race::PlayerRace || $ship.owner == race::NeutralRace)
         tableRemove($tBounties, $ship);
      else if not ($ship->isScriptOnStack("plugin.guilds.bounty.move", 0))
      {
         $pilot = $ship->getPilotSpeaker();
         if ($pilot->exists())
         {
            if not ($ship->isClass(classes::astronaut))
            {
               $table = $tBounties[$ship];
               START $ship->call("plugin.guilds.bounty.move", $table);
            }
         }
      }
   }

// check if we should create a new bounty
   $count = table::size($tBounties);
   $max = $tSettings["max.bounty"];
   if ($count < $max)
   {
      $max = $tSettings["max.bounty.race"];
      DBG2("Guilds: %s bounties %s, creating more", $guild, $count);
      this->call("plugin.guilds.createbounty", $max, $guild.table, $bounty.type);
   }
}


// ==========================
// check if the guild hq is still available
// ==========================

sub CheckShipyard()
{
   $guild.table = $tData[$guild];
   if ($guild.table)
   {
      $tHQ = $guild.table["shipyard"];
      $is.hq = FALSE;
      gosub CheckStation;
   }
}


sub CheckHQ()
{
   $guild.table = $tData[$guild];
   if ($guild.table)
   {
      $tHQ = $guild.table["hq"];
      $is.hq = TRUE;
      gosub CheckStation;
   }
}


sub CheckStation()
{
   if ($tHQ)
   {
      $hq = $tHQ["obj"];
      if ($hq->exists())
      {
         $tHQ["build.count"] = 0;
      }
      else
      {
         $build = FALSE;
         $destroyed = $tHQ["destroyed"];
         if ($destroyed == -1)
         {
            $build = TRUE;
         }
         else
         {
            $current.time = player::getTime();
            $respawn = $tSettings["hq.respawn"];
            if ($current.time > ($destroyed + ($respawn * 60)))
            {
               $hq.sector = $tHQ["sector"];
               $player.sector = PLAYERSHIP->getSector();
               if ($hq.sector != $player.sector)
               {
                  $build = TRUE;
               }
            }
         }

// only start the build every few guild cycles, so a build that is still running isn't started again
         if ($build)
         {
            $build.count = $tHQ["build.count"];
            if not ($build.count)
               $build.count = 0;
            $build.count = $build.count + 1;
            DBG3("Guilds: %s build wait %s of %s", $guild, $build.count, $count.hqbuild);
            if ($build.count >= $count.hqbuild)
            {
               $build.count = 0;
               DBG1("Guilds: starting buildhq for %s", $guild);
               START NULL->call("plugin.guilds.buildhq", $guild, $tHQ, $is.hq);
            }
            $tHQ["build.count"] = $build.count;
         }
      }
   }
}


// ==========================
// ==========================

sub CheckEcon()
{
   $current.time = player::getTime();
   $table = $tData[$var];
   $count = 0;
   if ($table)
   {
      $key = tableNext($table, null);
      while ($key)
      {
         $item = $key;
         $key = tableNext($table, $key);

         $value = $table[$item][3];
         if ($current.time > $value)
         {
            $value = $table[$item][1];
            $item->removeProductionMod($value);
            tableRemove($table, $item);
         }
      }
      $count = table::size($table);
      wait(10);
   }

   $value = $tSettings[$var];
   if ($value > $count)
   {
      if not ($table)
      {
         $table = table::alloc();
         $tData[$var] = $table;
      }
      $main.universe = mainUniverse();
      if not ($main.universe->exists())
         endsub;

// find a sector
      $array = $main.universe->findAllSectors(100, TRUE);
      if ($array)
      {
         while (array::size($array))
         {
            $size = array::size($array);
            $rnd = utils::random($size);
            $sector = $array[$rnd];
            array::remove($array, $rnd);

// only 1 product per sector
            if ($table[$sector])
               continue ;

// dont include enemy races
            $owner = $sector->getOwner();
            if ($owner == race::Xenon || $owner == race::Khaak)
               continue ;

// check for factories
            $tFacs = $sector->getFactoriesTable();
            if ($tFacs)
            {
               while (table::size($tFacs))
               {
                  $factory = tableGetRandom($tFacs);
                  tableRemove($tFacs, $factory);
                  if ($factory->exists())
                  {
// reset, otherwise a ware from an earlier factory (or from FillStocks) is reused
                     $ware = null;
                     $a = $factory->getProducts();
                     if ($a)
                     {
                        if (array::size($a))
                        {
                           $ware = array::random($a);
                        }
                     }
                     if not ($ware)
                        $ware = $factory->getProduct();
                     if ($ware)
                     {
                        $current.time = player::getTime();
                        $rnd = utils::randomFrom(21600, 43200);
                        $value = $current.time + $rnd;
                        $a = array::createSize(4, $sector, $ware, $modifier, $value, null, null, null, null);
                        $table[$sector] = $a;
                        DBG3("Guilds: %s event, sector %s, ware %s", $var, $sector, $ware);
                        $sector->addProductionMod($ware, $modifier, TRUE);
// add bbs article
                        $bbs.articles = $tData["bbs.articles"];
                        if ($bbs.articles)
                        {
                           $bbs = table::alloc();
                           $v = sprintf("%s.%s", $var, $sector, null, null, null);
                           $bbs.articles[$v] = $bbs;
                           $bbs["is.dynamic"] = TRUE;
                           $bbs["sector"] = $sector;
                           $bbs["range"] = 5;
                           $bbs["max"] = 3;
                           $bbs["expire"] = $value;
                           $maintype = ware::mainType($ware);
                           if ($maintype == SubTypes::Energy)
                           {
                              $type = 0;
                           }
                           else if ($maintype == SubTypes::Minerals)
                           {
                              $type = 2;
                           }
                           else
                           {
                              if (utils::random(2))
                              {
                                 $type = 5;
                              }
                              else
                              {
                                 $type = 7;
                              }
                           }
                           $variables = table::alloc();
                           $text = sprintf("%s", $ware, null, null, null, null);
                           $variables["$WARE$"] = $text;
                           if ($modifier > 100)
                           {
                              $text = this->call("plugin.bbs.econnews", 2200, $sector, $type, $variables);
                           }
                           else
                           {
                              $text = this->call("plugin.bbs.econnews", 2201, $sector, $type, $variables);
                           }
                           $bbs["text"] = $text;
                           $text = this->call("plugin.guilds.utils", "getTitle", $text, null);
                           if ($text)
                              $bbs["tab"] = $text;
                        }
                        endsub;
                     }
                  }
               }
            }
            wait(1);
         }

      }
   }
}


// ==========================
// Process the economy events
// ==========================

sub DoEconEvents()
{
   $var = "econ.sector.neg";
   $modifier = 50;
   gosub CheckEcon;
   $var = "econ.sector.pos";
   $modifier = 200;
   gosub CheckEcon;
}


// ==========================
// Fill up stocks
// ==========================

sub FillStocks()
{
   $fill.amt = 10;
   $ware = SS_WARE_OWP_SMALL;
   $array = galaxyGetAllShipyards($ware, TRUE);
   gosub FillStockArray;
   $ware = SS_WARE_OWP_MEDIUM;
   $array = galaxyGetAllShipyards($ware, TRUE);
   gosub FillStockArray;
   $ware = SS_WARE_OWP_LARGE;
   $array = galaxyGetAllShipyards($ware, TRUE);
   gosub FillStockArray;
}



sub FillStockArray()
{
   if ($array)
   {
      $i = array::size($array);
      while ($i)
      {
         dec($i);
         $station = $array[$i];
         if ($station->tradesWith($ware))
         {
            $free = $station->getWareFree($ware);
            $amt = $station->getWareCount($ware);
            if ($amt < $fill.amt)
            {
               $amt = $fill.amt - $amt;
               $amt = getMaxNumber($amt, $free, null, null, null);
               $station->addWare($amt, $ware);
            }
         }
      }
   }
}



sub ExpireTrades()
{
   $current.time = player::getTime();
   if ($array)
   {
      $i = array::size($array);
      while ($i)
      {
         dec($i);
         $expire = $array[$i][3];
         if ($current.time >= $expire)
         {
            $qty = $array[$i][1];
            $guild = $array[$i][4];
            $xp = $array[$i][5];
            $max = $array[$i][7];
// no xp if the max is missing (avoids a divide by zero)
            if ($max > 0)
            {
               $percent = fixedMultiDivide($qty, 100, $max);
               $percent = 100 - $percent;
               $xp = math::linearInterp(0, $xp, 0, 100, $percent);
               DBG2("Guilds: trade expired, %s xp for %s", $xp, $guild);
               this->call("plugin.guilds.doexp", $xp, $guild, 2000);
            }
            array::remove($array, $i);
         }
      }
   }
}



sub DoWormholes()
{
   if (PLAYERSHIP->getWareCount(SS_WARE_WORMHOLE_TRACK))
   {
      $current.time = player::getTime();
      $data = $tData["wormholes.reset"];
      if (!$data || $current.time > $data)
      {
         $time = $current.time + 120;
         $tData["wormholes.reset"] = $time;

         $data = $tData["wormholes"];
         if not ($data)
         {
            $data = array::alloc(0);
            $tData["wormholes"] = $data;
         }

         $i = array::size($data);
         while ($i)
         {
            dec($i);
            $time = $data[$i][3];
            if ($current.time > $time)
            {
               $wormhole = $i;
               gosub RemoveWormhole;
            }
         }

         $tmp = $tSettings["wormholes"];
         $size = array::size($data);
         if ($tmp > $size)
         {
            gosub CreateWormhole;
         }
         else if ($tmp < $size)
         {
            $wormhole = utils::random($size);
            gosub RemoveWormhole;
         }
      }
   }
}



sub RemoveWormhole()
{
   DBG1("Guilds: removing wormhole %s", $wormhole);
   $gate1 = $data[$wormhole][0];
   $gate2 = $data[$wormhole][1];
   if ($gate1->isInActiveSector())
      $gate1->showEffect(46);
   if ($gate2->isInActiveSector())
      $gate2->showEffect(46);
   if ($gate1->exists())
      $gate1->destruct(TRUE);
   if ($gate2->exists())
      $gate2->destruct(TRUE);
   array::remove($data, $wormhole);
}



sub CreateWormhole()
{
   $main.universe = mainUniverse();
   if not ($main.universe->exists())
      endsub;
   $array = $main.universe->findAllSectors(100, TRUE);
   if not ($array)
      endsub;

// leave out the sectors that already have a wormhole (the data holds the gates, so use their sector)
   $wormhole = array::size($data);
   while ($wormhole)
   {
      dec($wormhole);
      $gate = $data[$wormhole][0];
      if ($gate->exists())
      {
         $sector = $gate->getSector();
         arrayFindRemove($sector, $array);
      }
      $gate = $data[$wormhole][1];
      if ($gate->exists())
      {
         $sector = $gate->getSector();
         arrayFindRemove($sector, $array);
      }
   }

// need two sectors, one for each end
   if (array::size($array) < 2)
      endsub;
   $sector = array::random($array);
   arrayFindRemove($sector, $array);
   $dest.sector = array::random($array);
   $array = array::alloc(4);
   $array[2] = $current.time;
   $time = utils::randomFrom(36000, 108000);
   $time = $current.time + $time;
   $array[3] = $time;
   $sec.x = $dest.sector->getSectorX();
   $sec.y = $dest.sector->getSectorY();
   $x = utils::randomFrom(-60000, 60000);
   $y = utils::randomFrom(-6000, 6000);
   $z = utils::randomFrom(-60000, 60000);
   $gate = create::gate(26, $sector, $x, $y, $z, 4, $sec.x, $sec.y, 5);
   if ($gate->isInActiveSector())
      $gate->showEffect(46);
   $array[0] = $gate;
   $sec.x = $sector->getSectorX();
   $sec.y = $sector->getSectorY();
   $x = utils::randomFrom(-60000, 60000);
   $y = utils::randomFrom(-6000, 6000);
   $z = utils::randomFrom(-60000, 60000);
   $gate = create::gate(26, $dest.sector, $x, $y, $z, 5, $sec.x, $sec.y, 4);
   if ($gate->isInActiveSector())
      $gate->showEffect(46);
   $array[1] = $gate;
   array::append($data, $array);
   DBG2("Guilds: wormhole created, %s to %s", $sector, $dest.sector);
}


// ==========================

sub CreateTasks()
{
   $current.time = player::getTime();
   $time = $tData[$guild]["last.tasks"];
   if (!$time || ($time + 120) < $current.time)
   {
      $tData[$guild]["last.tasks"] = $current.time;
      $count = 0;
      $table = $tData["tasks"];
      if not ($table)
      {
         $table = table::alloc();
         $tData["tasks"] = $table;
      }
      $next = tableNext($table, null);
      while ($next)
      {
         $id = $next;
         $next = tableNext($table, $next);
         $data = $table[$id][0];
         if ($data == $guild)
         {
            inc($count);
            $data = $table[$id][11];
            if ($data < $current.time)
            {
               $data = $table[$id][5];
               if ($data == "created")
               {
                  $table[$id][5] = "timeout";
                  $data = $current.time + 600;
                  $table[$id][11] = $data;
               }
               else if ($data == "timeout")
               {
                  tableRemove($table, $id);
               }
            }
         }
      }
      if ($count < 50)
      {
         $array = null;
         if ($guild == "merc")
         {
            $array = array::create("attackway", null, null, null, null);
         }

         if ($array)
         {
            $task = array::random($array);
            $races = getRaceArrayFiltered(TRUE, TRUE, TRUE);
            arrayFindRemove(race::Xenon, $races);
            arrayFindRemove(race::Khaak, $races);
            arrayFindRemove(race::ATF, $races);
            this->call("plugin.guilds.createtask", $guild, $races, $task, null, null);
            if ($count < 40)
            {
               $task = array::random($array);
               this->call("plugin.guilds.createtask", $guild, $races, $task, null, null);
               $task = array::random($array);
               this->call("plugin.guilds.createtask", $guild, $races, $task, null, null);
            }
            if ($count < 20)
            {
               $task = array::random($array);
               this->call("plugin.guilds.createtask", $guild, $races, $task, null, null);
               $task = array::random($array);
               this->call("plugin.guilds.createtask", $guild, $races, $task, null, null);
            }
            wait(100);
         }
      }
   }
}

// ==========================
