pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import qs.config
import qs.components
import "weather.js" as Forecast

Singleton {
    id: root

    readonly property var cfg: Config.values.weather
    readonly property bool wanted: root.cfg.show
    readonly property bool imperial: root.cfg.units === "imperial"
    readonly property string location: root.cfg.location ?? ""
    readonly property bool online: Networking.connectivity === NetworkConnectivity.Full

    property var current: null
    property double fetchedAt: 0
    property double failedAt: 0
    property string fetchedFor: ""
    property string place: ""
    property var coordinates: null
    property var wttrData: null
    property var outlook: []
    property bool outlookImperial: false
    property string failure: ""
    property string failedFor: ""
    property var suggestion: null
    property string suggestedFor: ""
    property string placeQuery: ""
    property var places: []
    property string placesFor: ""
    property bool placesFailed: false
    property var placeCache: ({})

    readonly property bool failed: root.wanted && root.failure !== ""
    readonly property bool ready: root.wanted && !!root.current && (root.failure === "" || root.failure !== "place" && root.failedFor === root.fetchedFor)
    readonly property bool stale: root.ready && root.failed
    readonly property bool loading: reader.running
    readonly property var failureLook: Forecast.failureLook(root.failure)
    readonly property bool suggesting: suggester.running
    readonly property bool findingPlaces: placeDelay.running || placeFinder.running
    readonly property var placeSuggestion: root.failed && root.failure === "place" && root.failedFor === root.location && root.suggestedFor === root.location ? root.suggestion : null
    readonly property string temperature: root.current ? Forecast.temperatureText(root.imperial ? root.current.temp_F : root.current.temp_C, root.imperial) : ""
    readonly property string summary: root.current?.weatherDesc?.[0]?.value ?? ""
    readonly property var forecast: root.outlook.length > 0 && root.outlookImperial === root.imperial ? root.outlook : Forecast.wttrDays(root.wttrData, root.imperial)
    readonly property bool forecastReady: root.forecast.length > 0 && (root.failure === "" || root.ready)
    readonly property string forecastSource: root.outlook.length > 0 && root.outlookImperial === root.imperial ? "open-meteo" : "wttr"
    readonly property bool night: clock.hours < 6 || clock.hours >= 20
    readonly property string icon: root.iconFor(Number(root.current?.weatherCode ?? 0), root.night)

    SharedService {
        id: link

        name: "weather"
        owner: root
        keys: ["current", "place", "failure", "failedFor", "fetchedFor", "fetchedAt", "suggestion", "suggestedFor"]
    }

    function iconFor(code: int, dark: bool): string {
        return Forecast.wttrIcon(code, dark);
    }

    function loadOutlook(): void {
        if (Host.guest || !root.wanted || !root.coordinates || outlookReader.running)
            return;
        outlookReader.imperial = root.imperial;
        outlookReader.command = ["curl", "-fsS", "--max-time", "10", Forecast.outlookUrl(root.coordinates, root.imperial)];
        outlookReader.running = true;
    }

    onImperialChanged: root.loadOutlook()
    onLocationChanged: root.refresh()
    onOnlineChanged: if (root.online && root.failure === "offline")
        root.retry()

    function refresh(): void {
        const place = root.location;
        const fresh = Date.now() - root.fetchedAt < Math.max(5, root.cfg.minutes) * 60000;
        if (!fresh || place !== root.fetchedFor || root.failure !== "")
            root.retry();
    }

    function keepFresh(): void {
        if (root.failure !== "" && Date.now() - root.failedAt < Math.max(5, root.cfg.minutes) * 60000)
            return;
        root.refresh();
    }

    function retry(): void {
        if (Host.guest || !root.wanted || reader.running)
            return;
        const place = root.location;
        reader.place = place;
        reader.command = ["curl", "-sS", "--max-time", "10", "-w", "\n%{http_code} %{exitcode}", `https://wttr.in/${encodeURIComponent(place)}?format=j1`];
        reader.running = true;
    }

    function take(place: string, output: string): void {
        const answer = Forecast.readWttr(output);
        if (answer.failure) {
            root.failure = answer.failure;
            root.failedFor = place;
            root.failedAt = Date.now();
            root.suggest();
            return;
        }
        root.failure = "";
        root.failedFor = "";
        root.current = answer.data.current_condition[0];
        root.wttrData = answer.data;
        root.place = Forecast.placeOf(answer.data);
        root.coordinates = Forecast.coordsOf(answer.data);
        root.fetchedAt = Date.now();
        root.fetchedFor = place;
        root.loadOutlook();
    }

    function suggest(): void {
        const place = root.failedFor;
        if (root.failure !== "place" || place === root.suggestedFor || suggester.running)
            return;
        root.suggestedFor = place;
        root.suggestion = null;
        const command = Forecast.suggestionCommand(place);
        if (!command.length)
            return;
        suggester.place = place;
        suggester.command = command;
        suggester.running = true;
    }

    function lookUp(text: string): void {
        root.placeQuery = text;
        placeDelay.restart();
    }

    function stopLooking(): void {
        root.placeQuery = "";
        placeDelay.stop();
        root.places = [];
        root.placesFor = "";
    }

    function findPlaces(): void {
        const text = root.placeQuery;
        const key = Forecast.folded(Forecast.placeName(text));
        const command = Forecast.typeaheadCommand(text);
        root.placesFailed = false;
        if (!command.length) {
            root.places = [];
            root.placesFor = text;
            return;
        }
        const known = root.placeCache[key];
        if (known) {
            root.places = Forecast.placeMatches(text, known);
            root.placesFor = text;
            return;
        }
        if (placeFinder.running)
            return;
        placeFinder.query = text;
        placeFinder.key = key;
        placeFinder.command = command;
        placeFinder.running = true;
    }

    function useConnection(): void {
        Config.set("weather.location", "");
    }

    function usePlace(text: string): void {
        Config.set("weather.location", text.trim());
    }

    function useSuggestion(): void {
        if (root.placeSuggestion)
            Config.set("weather.location", root.placeSuggestion.text);
    }

    Process {
        id: suggester

        property string place: ""

        stdout: StdioCollector {
            onStreamFinished: if (suggester.place === root.suggestedFor)
                root.suggestion = Forecast.suggestPlace(suggester.place, Forecast.geocodeResults(text))
        }

        onRunningChanged: if (!suggester.running)
            Qt.callLater(root.suggest)
    }

    Timer {
        id: placeDelay

        interval: 350
        onTriggered: root.findPlaces()
    }

    Process {
        id: placeFinder

        property string query: ""
        property string key: ""

        stdout: StdioCollector {
            onStreamFinished: {
                const results = Forecast.geocodeResults(text);
                if (results.length) {
                    const cache = Object.keys(root.placeCache).length > 40 ? {} : root.placeCache;
                    cache[placeFinder.key] = results;
                    root.placeCache = cache;
                }
                if (placeFinder.query === root.placeQuery) {
                    root.placesFailed = text.trim() === "";
                    root.places = Forecast.placeMatches(placeFinder.query, results);
                    root.placesFor = placeFinder.query;
                }
            }
        }

        onRunningChanged: if (!placeFinder.running && root.placeQuery !== "" && placeFinder.query !== root.placeQuery)
            placeDelay.restart()
    }

    Process {
        id: reader

        property string place: ""

        stdout: StdioCollector {
            onStreamFinished: root.take(reader.place, text)
        }

        onRunningChanged: if (!reader.running && reader.place !== root.location)
            Qt.callLater(root.retry)
    }

    Process {
        id: outlookReader

        property bool imperial: false

        stdout: StdioCollector {
            onStreamFinished: {
                let days = [];
                try {
                    days = Forecast.outlookDays(JSON.parse(text));
                } catch (e) {}
                root.outlook = days;
                root.outlookImperial = outlookReader.imperial;
                if (outlookReader.imperial !== root.imperial)
                    Qt.callLater(root.loadOutlook);
            }
        }
    }

    WallClock {
        id: clock

        precision: WallClock.Hours
        enabled: root.wanted
    }
}
