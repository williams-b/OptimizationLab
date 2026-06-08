import http from 'k6/http'
import { check, sleep } from 'k6'
import { getProfile, getScaledStages } from './trafficProfiles.js'

function randomFrom(items) {
  return items[Math.floor(Math.random() * items.length)]
}

function trimTrailingSlash(url) {
  return url.endsWith('/') ? url.slice(0, -1) : url
}

export function buildOptions() {
  const profile = __ENV.PROFILE || 'fullDay'
  const compressionFactor = Number.parseFloat(__ENV.COMPRESSION_FACTOR || '1')
  const stages = getScaledStages(profile, compressionFactor)

  return {
    discardResponseBodies: true,
    scenarios: {
      web_traffic: {
        executor: 'ramping-vus',
        startVUs: 1,
        stages,
        gracefulRampDown: '30s'
      }
    },
    thresholds: {
      http_req_failed: ['rate<0.05'],
      http_req_duration: ['p(90)<900', 'p(95)<1300']
    },
    tags: {
      profile,
      profileDescription: getProfile(profile).description,
      target: __ENV.TARGET_NAME || 'unknown-target'
    }
  }
}

export function runJourney(paths) {
  const rawBaseUrl = __ENV.BASE_URL

  if (!rawBaseUrl) {
    throw new Error('Missing BASE_URL environment variable.')
  }

  const baseUrl = trimTrailingSlash(rawBaseUrl)
  const selectedPath = randomFrom(paths)
  const url = `${baseUrl}${selectedPath}`

  const response = http.get(url, {
    headers: {
      'Cache-Control': 'no-cache'
    }
  })

  check(response, {
    'response status is success/redirect': (r) => r.status >= 200 && r.status < 400,
    'response time under 2s': (r) => r.timings.duration < 2000
  })

  const thinkMin = Number.parseFloat(__ENV.THINK_TIME_MIN || '1')
  const thinkMax = Number.parseFloat(__ENV.THINK_TIME_MAX || '3')
  const waitTime = thinkMin + Math.random() * Math.max(0, thinkMax - thinkMin)
  sleep(waitTime)
}
