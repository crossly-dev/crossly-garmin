// The normal build: no demo data. monkey.demo.jungle swaps this file for demo/DemoOn.mc.
import Toybox.Lang;

(:live)
module Demo {

    function enabled() as Boolean {
        return false;
    }

    function today() as Dictionary {
        return {} as Dictionary;
    }

    function orders() as Array<Order> {
        return [] as Array<Order>;
    }
}
