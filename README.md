# DmRuby

该仓库主要提供Ruby访问达梦数据库的编程接口。

## 主要功能

支持的功能包括连接数据库，执行语句，绑定参数执行语句以及获取结果集等功能。

## 使用方法

1、在源码目录下执行以下命令生成gem

```
gem build dm.gemspec
```

2、Linux x86_64 默认使用 gem 内置的 DM 客户端，直接安装：

```
gem install dmRuby-x.x.x.gem
```

也可以配置 `DM_HOME` 使用外部客户端：

```
DM_HOME=/path/to/dm_home gem install dmRuby-x.x.x.gem
```

或者直接指定 DPI 的目录：

```
gem install dmRuby-x.x.x.gem -- --with-dm-include=/path/to/include --with-dm-lib=/path/to/bin
```

