.pragma library

const progressSteps = 16;
const opticalSteps = [20, 24, 40, 48];
const fillSteps = 4;

function between(from, to, progress) {
    const held = Math.round(Math.max(0, Math.min(1, progress)) * progressSteps) / progressSteps;
    return from + (to - from) * held;
}

function opticalSize(value) {
    let best = opticalSteps[0];
    for (let i = 1; i < opticalSteps.length; i++)
        if (Math.abs(opticalSteps[i] - value) < Math.abs(best - value))
            best = opticalSteps[i];
    return best;
}

function iconFill(progress) {
    return Math.round(Math.max(0, Math.min(1, progress)) * fillSteps) / fillSteps;
}
