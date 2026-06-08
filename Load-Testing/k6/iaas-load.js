import { buildOptions, runJourney } from './shared.js'

export const options = buildOptions()

const iaasPaths = ['/', '/index.html']

export default function () {
  runJourney(iaasPaths)
}
