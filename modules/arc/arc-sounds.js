function helper(path, volume, files) {
    return [path, volume.toFixed(2)].concat(files);
}

function fallback(volume, file) {
    return ["pw-play", "--volume", volume.toFixed(2), file];
}
