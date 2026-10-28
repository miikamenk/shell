pragma Singleton

import Quickshell
import Caelestia.Config
import Caelestia.I18n

Singleton {
    id: root

    function open(list: var, url: string): void {
        list.screenState.launcher = false;
        Quickshell.execDetached(["xdg-open", url]);
    }

    function engineResult(engine: var, search: string): var {
        return {
            name: Tr.tr("Search %1").arg(engine.name),
            desc: search || Tr.tr("Type to search, or start with an engine key like \"%1\"").arg(engine.key),
            icon: engine.icon || "travel_explore",
            onClicked: list => {
                if (search)
                    root.open(list, engine.url.replace("%s", encodeURIComponent(search)));
            }
        };
    }

    function query(text: string): var {
        const engines = GlobalConfig.launcher.webEngines.values.filter(e => e.key && e.url);
        let search = text.slice(GlobalConfig.launcher.webPrefix.length).trim();

        // "yt lofi" searches only that engine
        const space = search.indexOf(" ");
        const key = space < 0 ? search : search.slice(0, space);
        const keyed = engines.find(e => e.key === key);
        if (keyed && space > 0)
            return [engineResult(keyed, search.slice(space + 1).trim())];

        const results = [];
        if (/^(https?:\/\/)?[\w-]+(\.[\w-]+)+(:\d+)?(\/\S*)?$/.test(search)) {
            const url = /^https?:\/\//.test(search) ? search : `https://${search}`;
            results.push({
                name: Tr.tr("Open %1").arg(search),
                desc: url,
                icon: "open_in_new",
                onClicked: list => root.open(list, url)
            });
        }

        const def = engines.find(e => e.key === GlobalConfig.launcher.defaultWebEngine) ?? engines[0];
        for (const engine of [def, ...engines.filter(e => e !== def)])
            if (engine)
                results.push(engineResult(engine, search));
        return results;
    }
}
