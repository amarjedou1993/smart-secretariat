const puppeteer = require('/tmp/shots/node_modules/puppeteer-core');
const fs=require('fs');
(async () => {
  const b = await puppeteer.launch({executablePath: '/usr/bin/google-chrome', args: ['--no-sandbox']});
  const [svg, out, size] = process.argv.slice(2);
  const p = await b.newPage();
  await p.setViewport({width: +size, height: +size});
  const data = fs.readFileSync(svg,'utf8');
  await p.setContent(`<html><body style="margin:0;background:transparent">${data.replace(/<\?xml[^>]*>/,'').replace('<svg','<svg style="width:'+size+'px;height:'+size+'px;display:block"')}</body></html>`);
  await p.screenshot({path: out, omitBackground: true});
  await b.close();
})();
