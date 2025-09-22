import { Config } from 'remotion';

Config.setImageFormat('png');
Config.setCodec('h264');
Config.setConcurrency(Math.max(1, Math.floor((require('os').cpus()?.length || 4) / 2)));
Config.setOverwriteOutput(true);

