// The normal build: no demo data. monkey.demo.jungle swaps this file for demo/DemoOn.mc.
import Toybox.Lang;

(:live, :glance)
module Demo {

    function enabled() as Boolean {
        return false;
    }

    function today() as Dictionary {
        return {} as Dictionary;
    }
}

(:live)
module DemoOrders {

    function all() as Array<Order> {
        return [] as Array<Order>;
    }
}
