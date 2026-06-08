const profileMap = {
  morning: {
    description: 'Morning traffic ramp (commute/start-of-day growth).',
    stages: [
      { duration: '5m', target: 10 },
      { duration: '10m', target: 35 },
      { duration: '5m', target: 45 }
    ]
  },
  flash: {
    description: 'Flash sale burst with sharp spike and short sustain.',
    stages: [
      { duration: '2m', target: 60 },
      { duration: '3m', target: 180 },
      { duration: '2m', target: 220 },
      { duration: '3m', target: 80 }
    ]
  },
  evening: {
    description: 'Evening slowdown after business peak.',
    stages: [
      { duration: '5m', target: 40 },
      { duration: '10m', target: 20 },
      { duration: '5m', target: 5 }
    ]
  },
  fullDay: {
    description: 'Combined day profile: morning, flash spike, evening taper.',
    stages: [
      { duration: '5m', target: 10 },
      { duration: '10m', target: 35 },
      { duration: '5m', target: 45 },
      { duration: '2m', target: 60 },
      { duration: '3m', target: 180 },
      { duration: '2m', target: 220 },
      { duration: '3m', target: 80 },
      { duration: '5m', target: 40 },
      { duration: '10m', target: 20 },
      { duration: '5m', target: 5 }
    ]
  }
}

function parseDurationToSeconds(duration) {
  const value = Number.parseInt(duration.slice(0, -1), 10)
  const unit = duration.slice(-1).toLowerCase()

  if (unit === 's') return value
  if (unit === 'm') return value * 60
  if (unit === 'h') return value * 60 * 60

  throw new Error(`Unsupported duration unit in ${duration}`)
}

function toDurationString(totalSeconds) {
  if (totalSeconds < 60) {
    return `${Math.max(1, Math.round(totalSeconds))}s`
  }

  const minutes = Math.max(1, Math.round(totalSeconds / 60))
  return `${minutes}m`
}

export function getProfile(profileName) {
  return profileMap[profileName] || profileMap.fullDay
}

export function getScaledStages(profileName, compressionFactor) {
  const profile = getProfile(profileName)

  if (!compressionFactor || compressionFactor <= 1) {
    return profile.stages
  }

  return profile.stages.map((stage) => {
    const baseSeconds = parseDurationToSeconds(stage.duration)
    const scaledSeconds = baseSeconds / compressionFactor

    return {
      duration: toDurationString(scaledSeconds),
      target: stage.target
    }
  })
}

export const profileNames = Object.keys(profileMap)
