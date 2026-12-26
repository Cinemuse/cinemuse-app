import 'package:cinemuse_app/core/services/system/device_name_reader.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Linux: the name is the PRETTY_NAME line', () {
    expect(
      DeviceNameReader.parseLinuxName(
        'NAME="Ubuntu"\nPRETTY_NAME="Ubuntu 24.04.1 LTS"\nID=ubuntu\n',
      ),
      'Ubuntu 24.04.1 LTS',
    );
    expect(DeviceNameReader.parseLinuxName('PRETTY_NAME=Arch\n'), 'Arch');
    expect(DeviceNameReader.parseLinuxName('NAME="Ubuntu"\n'), isNull);
  });

  // The tests run on Windows and Linux: the computer running them answers.
  test('this computer says what it is, without quotes', () async {
    final name = await DeviceNameReader.read();

    expect(name, matches(RegExp('^(Windows|Linux, )')));
    expect(name, isNot(contains('"')));
  });
}
