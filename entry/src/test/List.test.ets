import localUnitTest from './LocalUnit.test';
import serviceTest from './Service.test';

export default function testsuite() {
  localUnitTest();
  serviceTest();
}
