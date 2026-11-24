// Build do bundle (yarn build; yarn build --watch no bin/dev). Minifica só com
// RAILS_ENV=production, que o assets:precompile do deploy define: em dev e nos
// testes o bundle fica legível (stack trace e erro de console).
import * as esbuild from 'esbuild'

const options = {
  entryPoints: ['app/javascript/application.js'],
  bundle: true,
  sourcemap: true,
  format: 'esm',
  outdir: 'app/assets/builds',
  publicPath: '/assets',
  minify: process.env.RAILS_ENV === 'production',
  logLevel: 'warning',
}

if (process.argv.includes('--watch')) {
  const context = await esbuild.context(options)
  await context.watch()
} else {
  await esbuild.build(options)
}
