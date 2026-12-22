// Returns the main universe sector (stored in the global "main.universe"), or null if there is none
function VARSECTOR mainUniverse()
{
    $main.universe = data::get("main.universe");
    if ($main.universe->exists())
        return $main.universe;

    $main.universe = sector::get(0, 0);
    if ($main.universe->exists())
        return $main.universe;

    // scan every sector, the inner counter has to restart for each column
    $x = 0;
    $max.x = getMaxSectorX();
    $max.y = getMaxSectorY();
    while ($x < $max.x)
    {
        $y = 0;
        while ($y < $max.y)
        {
            $main.universe = sector::get($x, $y);
            if ($main.universe->exists())
            {
                data::set("main.universe", $main.universe);
                return $main.universe;
            }
            inc($y);
        }
        inc($x);
        wait(1);
    }
    return null;
}
