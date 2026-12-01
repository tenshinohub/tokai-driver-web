(() => {
  const mapSection = document.querySelector(".map-link");
  const mapContainer = document.querySelector(".map-background");

  if (!mapSection || !mapContainer) {
    throw new Error("The map background elements were not found.");
  }

  if (!window.MAPTILER_API_KEY || window.MAPTILER_API_KEY === "YOUR_MAPTILER_API_KEY") {
    console.error("Set MAPTILER_API_KEY in map-config.js to load the map background.");
  } else if (!window.maplibregl) {
    console.error("MapLibre GL JS failed to load; the map background is unavailable.");
  } else {
    const map = new window.maplibregl.Map({
      container: mapContainer,
      style: `https://api.maptiler.com/maps/streets-v2/style.json?key=${encodeURIComponent(window.MAPTILER_API_KEY)}`,
      center: [137.0, 35.0],
      zoom: 8,
      interactive: false,
      attributionControl: false,
      transformStyle: (_previousStyle, nextStyle) => ({
        ...nextStyle,
        layers: nextStyle.layers.map((layer) =>
          layer.type === "symbol"
            ? {
                ...layer,
                layout: { ...layer.layout, visibility: "none" },
              }
            : layer
        ),
      }),
    });

    map.on("error", (event) => {
      console.error("MapTiler background map failed to load:", event.error);
    });
  }
})();
