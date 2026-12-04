import { Injectable } from '@nestjs/common';

@Injectable()
export class AppService {
  welcomeHtml(engine: string): string {
    return `<div style="padding: 2rem; font-family: system-ui, sans-serif;"><h1 style="color: #e0234e; font-size: 2rem; font-weight: bold;">NestJS - It works!</h1><p style="margin-top: 1rem; color: #666;">Your NestJS application is running successfully. Database: <code>${engine}</code> (see <code>/db-status</code>).</p></div>`;
  }
}
