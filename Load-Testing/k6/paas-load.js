import { buildOptions, runJourney } from './shared.js'

export const options = buildOptions()

const paasPaths = ['/']

export default function () {
  runJourney(paasPaths)
}
