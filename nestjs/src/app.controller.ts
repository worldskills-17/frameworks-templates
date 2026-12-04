import { Controller, Get, Header } from '@nestjs/common';
import { AppService } from './app.service';
import { DatabaseService, DatabaseStatus } from './database.service';

@Controller()
export class AppController {
  constructor(
    private readonly appService: AppService,
    private readonly database: DatabaseService,
  ) {}

  @Get()
  getRoot(): string {
    return this.appService.welcomeHtml(this.database.engine);
  }

  @Get('test')
  getTest(): { msg: string } {
    return { msg: 'This is CORS-enabled for all origins!' };
  }

  @Get('health')
  @Header('Content-Type', 'text/plain; charset=utf-8')
  getHealth(): string {
    return 'ok';
  }

  @Get('db-status')
  getDbStatus(): Promise<DatabaseStatus> {
    return this.database.status();
  }
}
